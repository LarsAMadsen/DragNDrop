namespace DefaultPublisher.DragNDrop;

codeunit 50100 "Calendar Management"
{
    Permissions = tabledata "Calendar Audit Entry" = I;

    procedure BuildSnapshot(CalendarNo: Code[20]; FromDate: Date; ToDate: Date; ViewName: Text): Text
    var
        Calendar: Record "Calendar Header";
        Task: Record "Calendar Task";
        Availability: Record "Calendar Availability";
        Snapshot: JsonObject;
        CalendarJson: JsonObject;
        Tasks: JsonArray;
        AvailabilityItems: JsonArray;
        CurrentDate: Date;
        LastDate: Date;
        OccurrenceEndDate: Date;
        TaskDuration: Integer;
        JsonText: Text;
    begin
        if not Calendar.Get(CalendarNo) then
            Error('Calendar %1 does not exist.', CalendarNo);

        Snapshot.Add('version', 1);
        Snapshot.Add('calendarNo', CalendarNo);
        Snapshot.Add('view', ViewName);
        Snapshot.Add('fromDate', Format(FromDate, 0, 9));
        Snapshot.Add('toDate', Format(ToDate, 0, 9));

        CalendarJson.Add('name', Calendar.Name);
        CalendarJson.Add('weekStartsOn', Format(Calendar."Week Starts On"));
        CalendarJson.Add('defaultView', Format(Calendar."Default View"));
        CalendarJson.Add('theme', Format(Calendar.Theme));
        CalendarJson.Add('timeZoneId', Calendar."Time Zone ID");
        CalendarJson.Add('showWeekNumbers', Calendar."Show Week Numbers");
        CalendarJson.Add('showAxisLabels', Calendar."Show Axis Labels");
        Snapshot.Add('calendar', CalendarJson);

        Task.SetRange("Calendar No.", CalendarNo);
        Task.SetFilter("Start Date", '..%1', ToDate);
        if Task.FindSet() then
            repeat
                LastDate := Task."Recurrence Until";
                if LastDate = 0D then
                    LastDate := ToDate;
                if LastDate > ToDate then
                    LastDate := ToDate;
                CurrentDate := Task."Start Date";
                TaskDuration := Task."End Date" - Task."Start Date";
                while (CurrentDate <= LastDate) and (CurrentDate <> 0D) do begin
                    if TaskOccursOnDate(Task, CurrentDate) then begin
                        OccurrenceEndDate := CurrentDate;
                        if TaskDuration > 0 then
                            OccurrenceEndDate := CalcDate(StrSubstNo('<%1D>', TaskDuration), CurrentDate);
                        if (OccurrenceEndDate >= FromDate) and (CurrentDate <= ToDate) then
                            AddTaskOccurrence(Tasks, Task, CurrentDate);
                    end;
                    CurrentDate := CalcDate('<1D>', CurrentDate);
                end;
            until Task.Next() = 0;

        Availability.SetRange("Calendar No.", CalendarNo);
        Availability.SetFilter("Valid From", '..%1', ToDate);
        if Availability.FindSet() then
            repeat
                CurrentDate := FromDate;
                while CurrentDate <= ToDate do begin
                    if AvailabilityOccursOnDate(Availability, CurrentDate) then
                        AddAvailabilityOccurrence(AvailabilityItems, Availability, CurrentDate);
                    CurrentDate := CalcDate('<1D>', CurrentDate);
                end;
            until Availability.Next() = 0;

        Snapshot.Add('tasks', Tasks);
        Snapshot.Add('availability', AvailabilityItems);
        Snapshot.WriteTo(JsonText);
        exit(JsonText);
    end;

    procedure HandleAction(CalendarNo: Code[20]; Payload: Text)
    var
        Request: JsonObject;
        Token: JsonToken;
        ActionName: Text;
    begin
        if not Request.ReadFrom(Payload) then
            Error('The calendar request is not valid JSON.');
        if not Request.Get('action', Token) then
            Error('The calendar request is missing its action.');
        ActionName := Token.AsValue().AsText();

        case ActionName of
            'createTask':
                CreateTaskFromJson(CalendarNo, Request);
            'updateTask':
                UpdateTaskFromJson(CalendarNo, Request);
            'deleteTask':
                DeleteTaskFromJson(CalendarNo, Request);
            'cancelOccurrence':
                SaveOccurrenceException(CalendarNo, Request, true);
            'updateOccurrence':
                SaveOccurrenceException(CalendarNo, Request, false);
            else
                Error('Unsupported calendar action: %1.', ActionName);
        end;
    end;

    procedure ValidateCalendar(Calendar: Record "Calendar Header")
    begin
        if Calendar."No." = '' then
            Error('A calendar number is required.');
        if Calendar.Name = '' then
            Error('A calendar name is required.');
    end;

    procedure DeleteCalendarChildren(CalendarNo: Code[20])
    var
        Task: Record "Calendar Task";
        Availability: Record "Calendar Availability";
    begin
        Task.SetRange("Calendar No.", CalendarNo);
        if Task.FindSet() then
            repeat
                Task.Delete(true);
            until Task.Next() = 0;
        Availability.SetRange("Calendar No.", CalendarNo);
        if Availability.FindSet() then
            repeat
                Availability.Delete(true);
            until Availability.Next() = 0;
    end;

    procedure DeleteTaskExceptions(CalendarNo: Code[20]; TaskEntryNo: Integer)
    var
        Exception: Record "Calendar Recurrence Exception";
    begin
        Exception.SetRange("Calendar No.", CalendarNo);
        Exception.SetRange("Source Type", Exception."Source Type"::Task);
        Exception.SetRange("Source Entry No.", TaskEntryNo);
        if Exception.FindSet() then
            repeat
                Exception.Delete(true);
            until Exception.Next() = 0;
    end;

    procedure DeleteAvailabilityExceptions(CalendarNo: Code[20]; AvailabilityEntryNo: Integer)
    var
        Exception: Record "Calendar Recurrence Exception";
    begin
        Exception.SetRange("Calendar No.", CalendarNo);
        Exception.SetRange("Source Type", Exception."Source Type"::Availability);
        Exception.SetRange("Source Entry No.", AvailabilityEntryNo);
        if Exception.FindSet() then
            repeat
                Exception.Delete(true);
            until Exception.Next() = 0;
    end;

    procedure ValidateTaskInsert(Task: Record "Calendar Task")
    begin
        ValidateTask(Task, 0);
    end;

    procedure ValidateTaskModify(Task: Record "Calendar Task")
    begin
        ValidateTask(Task, Task."Entry No.");
    end;

    procedure ValidateAvailability(Availability: Record "Calendar Availability")
    var
        Calendar: Record "Calendar Header";
    begin
        if not Calendar.Get(Availability."Calendar No.") then
            Error('Select an existing calendar.');
        if Availability."Valid From" = 0D then
            Error('A valid-from date is required.');
        if (Availability."Valid Until" <> 0D) and (Availability."Valid Until" < Availability."Valid From") then
            Error('The availability end date cannot be before its start date.');
        if not Availability."All Day" and (Availability."Start Time" >= Availability."End Time") then
            Error('The availability end time must be after its start time. Overnight availability intervals are not supported.');
        if Availability."Recurrence Interval" < 1 then
            Error('The recurrence interval must be at least one week.');
    end;

    procedure LogCalendarInsert(Calendar: Record "Calendar Header")
    begin
        WriteAudit(Calendar."No.", 'Calendar', 0, 'Insert', '', CalendarSnapshot(Calendar));
    end;

    procedure LogCalendarModify(OldCalendar: Record "Calendar Header"; NewCalendar: Record "Calendar Header")
    begin
        WriteAudit(NewCalendar."No.", 'Calendar', 0, 'Modify', CalendarSnapshot(OldCalendar), CalendarSnapshot(NewCalendar));
    end;

    procedure LogCalendarDelete(Calendar: Record "Calendar Header")
    begin
        WriteAudit(Calendar."No.", 'Calendar', 0, 'Delete', CalendarSnapshot(Calendar), '');
    end;

    procedure LogTaskInsert(Task: Record "Calendar Task")
    begin
        WriteAudit(Task."Calendar No.", 'Task', Task."Entry No.", 'Insert', '', TaskSnapshot(Task));
    end;

    procedure LogTaskModify(OldTask: Record "Calendar Task"; NewTask: Record "Calendar Task")
    begin
        WriteAudit(NewTask."Calendar No.", 'Task', NewTask."Entry No.", 'Modify', TaskSnapshot(OldTask), TaskSnapshot(NewTask));
    end;

    procedure LogTaskDelete(Task: Record "Calendar Task")
    begin
        WriteAudit(Task."Calendar No.", 'Task', Task."Entry No.", 'Delete', TaskSnapshot(Task), '');
    end;

    procedure LogAvailabilityInsert(Availability: Record "Calendar Availability")
    begin
        WriteAudit(Availability."Calendar No.", 'Availability', Availability."Entry No.", 'Insert', '', AvailabilitySnapshot(Availability));
    end;

    procedure LogAvailabilityModify(OldAvailability: Record "Calendar Availability"; NewAvailability: Record "Calendar Availability")
    begin
        WriteAudit(NewAvailability."Calendar No.", 'Availability', NewAvailability."Entry No.", 'Modify', AvailabilitySnapshot(OldAvailability), AvailabilitySnapshot(NewAvailability));
    end;

    procedure LogAvailabilityDelete(Availability: Record "Calendar Availability")
    begin
        WriteAudit(Availability."Calendar No.", 'Availability', Availability."Entry No.", 'Delete', AvailabilitySnapshot(Availability), '');
    end;

    procedure LogExceptionInsert(Exception: Record "Calendar Recurrence Exception")
    begin
        WriteAudit(Exception."Calendar No.", 'Exception', Exception."Entry No.", 'Insert', '', ExceptionSnapshot(Exception));
    end;

    procedure LogExceptionModify(OldException: Record "Calendar Recurrence Exception"; NewException: Record "Calendar Recurrence Exception")
    begin
        WriteAudit(NewException."Calendar No.", 'Exception', NewException."Entry No.", 'Modify', ExceptionSnapshot(OldException), ExceptionSnapshot(NewException));
    end;

    procedure LogExceptionDelete(Exception: Record "Calendar Recurrence Exception")
    begin
        WriteAudit(Exception."Calendar No.", 'Exception', Exception."Entry No.", 'Delete', ExceptionSnapshot(Exception), '');
    end;

    local procedure ValidateTask(Task: Record "Calendar Task"; ExcludeEntryNo: Integer)
    var
        Calendar: Record "Calendar Header";
        CandidateDate: Date;
        LastDate: Date;
        DayCount: Integer;
    begin
        if not Calendar.Get(Task."Calendar No.") then
            Error('Select an existing calendar.');
        if (Task."Start Date" = 0D) or (Task."End Date" = 0D) then
            Error('Task start and end dates are required.');
        if Task."End Date" < Task."Start Date" then
            Error('The task end date cannot be before its start date.');
        if not Task."All Day" then begin
            if Task."Start Date" <> Task."End Date" then
                Error('Timed tasks must start and end on the same date.');
            if Task."End Time" <= Task."Start Time" then
                Error('The task end time must be after its start time.');
        end;
        if Task."Recurrence Interval" < 1 then
            Error('The recurrence interval must be at least one.');
        if Task."Recurrence Type" <> Task."Recurrence Type"::None then begin
            if Task."Recurrence Until" = 0D then
                Error('A recurrence end date is required.');
            if Task."Recurrence Until" < Task."Start Date" then
                Error('The recurrence end date cannot be before the task start date.');
            DayCount := Task."Recurrence Until" - Task."Start Date";
            if DayCount > 3660 then
                Error('A task recurrence cannot exceed ten years.');
        end;
        LastDate := Task."Start Date";
        if Task."Recurrence Type" <> Task."Recurrence Type"::None then
            LastDate := Task."Recurrence Until";
        CandidateDate := Task."Start Date";
        while CandidateDate <= LastDate do begin
            if TaskOccursOnDate(Task, CandidateDate) then begin
                if not IsTaskWithinAvailability(Task, CandidateDate) then
                    Error('The task on %1 is outside the calendar availability.', Format(CandidateDate, 0, 9));
                CheckTaskOverlap(Task, CandidateDate, ExcludeEntryNo);
            end;
            CandidateDate := CalcDate('<1D>', CandidateDate);
        end;
    end;

    local procedure IsTaskWithinAvailability(Task: Record "Calendar Task"; OccurrenceDate: Date): Boolean
    var
        CandidateDate: Date;
        LastDate: Date;
    begin
        CandidateDate := OccurrenceDate;
        LastDate := CalcDate(StrSubstNo('<%1D>', Task."End Date" - Task."Start Date"), OccurrenceDate);
        while CandidateDate <= LastDate do begin
            if not IsWithinAvailability(Task, CandidateDate) then
                exit(false);
            CandidateDate := CalcDate('<1D>', CandidateDate);
        end;
        exit(true);
    end;

    local procedure IsWithinAvailability(Task: Record "Calendar Task"; OccurrenceDate: Date): Boolean
    var
        Availability: Record "Calendar Availability";
        HasCoveringAvailability: Boolean;
        WeekStart: Date;
        ValidWeekStart: Date;
        WeekDistance: Integer;
        DayNumber: Integer;
    begin
        DayNumber := Date2DWY(OccurrenceDate, 1) - 1;
        Availability.SetRange("Calendar No.", Task."Calendar No.");
        Availability.SetRange("Day Of Week", DayNumber);
        Availability.SetFilter("Valid From", '..%1', OccurrenceDate);
        Availability.SetFilter("Valid Until", '%1|%2..', 0D, OccurrenceDate);
        if Availability.FindSet() then
            repeat
                ValidWeekStart := CalcDate('<-CW>', Availability."Valid From");
                WeekStart := CalcDate('<-CW>', OccurrenceDate);
                WeekDistance := (WeekStart - ValidWeekStart) div 7;
                if (WeekDistance mod Availability."Recurrence Interval" = 0) then begin
                    if Task."All Day" and Availability."All Day" then
                        HasCoveringAvailability := true
                    else
                        if (not Task."All Day") and (not Availability."All Day") and
                           (Availability."Start Time" <= Task."Start Time") and
                           (Availability."End Time" >= Task."End Time") then
                            HasCoveringAvailability := true;
                end;
            until (Availability.Next() = 0) or HasCoveringAvailability;
        exit(HasCoveringAvailability);
    end;

    local procedure CheckTaskOverlap(Task: Record "Calendar Task"; OccurrenceDate: Date; ExcludeEntryNo: Integer)
    var
        OtherTask: Record "Calendar Task";
        OtherStart: Time;
        OtherEnd: Time;
        StartDateTime: DateTime;
        EndDateTime: DateTime;
        OtherStartDateTime: DateTime;
        OtherEndDateTime: DateTime;
        TaskAllowsOverlap: Boolean;
        OtherAllowsOverlap: Boolean;
    begin
        if TaskOccurrenceCancelled(Task, OccurrenceDate) then
            exit;
        GetOccurrenceBounds(Task, OccurrenceDate, StartDateTime, EndDateTime, OtherStart, OtherEnd);
        TaskAllowsOverlap := OccurrenceAllowsOverlap(Task, OccurrenceDate);
        OtherTask.SetRange("Calendar No.", Task."Calendar No.");
        OtherTask.SetFilter("Start Date", '..%1', OccurrenceDate);
        if OtherTask.FindSet() then
            repeat
                if (OtherTask."Entry No." <> ExcludeEntryNo) and TaskOccursOnDate(OtherTask, OccurrenceDate) and
                    not TaskOccurrenceCancelled(OtherTask, OccurrenceDate) then begin
                    GetOccurrenceBounds(OtherTask, OccurrenceDate, OtherStartDateTime, OtherEndDateTime, OtherStart, OtherEnd);
                    OtherAllowsOverlap := OccurrenceAllowsOverlap(OtherTask, OccurrenceDate);
                    if (StartDateTime < OtherEndDateTime) and (EndDateTime > OtherStartDateTime) and
                              not (TaskAllowsOverlap and OtherAllowsOverlap) then
                        Error('This task overlaps another task on %1. Both tasks must allow overlap.', Format(OccurrenceDate, 0, 9));
                end;
            until OtherTask.Next() = 0;
    end;

    local procedure TaskOccurrenceCancelled(Task: Record "Calendar Task"; OccurrenceDate: Date): Boolean
    var
        Exception: Record "Calendar Recurrence Exception";
    begin
        Exception.SetRange("Calendar No.", Task."Calendar No.");
        Exception.SetRange("Source Type", Exception."Source Type"::Task);
        Exception.SetRange("Source Entry No.", Task."Entry No.");
        Exception.SetRange("Occurrence Date", OccurrenceDate);
        if Exception.FindFirst() then
            exit(Exception.Cancelled);
        exit(false);
    end;

    local procedure OccurrenceAllowsOverlap(Task: Record "Calendar Task"; OccurrenceDate: Date): Boolean
    var
        Exception: Record "Calendar Recurrence Exception";
    begin
        Exception.SetRange("Calendar No.", Task."Calendar No.");
        Exception.SetRange("Source Type", Exception."Source Type"::Task);
        Exception.SetRange("Source Entry No.", Task."Entry No.");
        Exception.SetRange("Occurrence Date", OccurrenceDate);
        if Exception.FindFirst() and Exception."Has Overrides" then
            exit(Exception."Override Allow Overlap");
        exit(Task."Allow Overlap");
    end;

    local procedure GetOccurrenceBounds(Task: Record "Calendar Task"; OccurrenceDate: Date; var StartDateTime: DateTime; var EndDateTime: DateTime; var StartTime: Time; var EndTime: Time)
    var
        EndDate: Date;
        StartDate: Date;
        IsAllDay: Boolean;
        DateOffset: Integer;
        Exception: Record "Calendar Recurrence Exception";
    begin
        StartDate := OccurrenceDate;
        StartTime := Task."Start Time";
        EndTime := Task."End Time";
        IsAllDay := Task."All Day";
        DateOffset := Task."End Date" - Task."Start Date";
        EndDate := OccurrenceDate;
        if DateOffset <> 0 then
            EndDate := CalcDate(StrSubstNo('<%1D>', DateOffset), OccurrenceDate);
        Exception.SetRange("Calendar No.", Task."Calendar No.");
        Exception.SetRange("Source Type", Exception."Source Type"::Task);
        Exception.SetRange("Source Entry No.", Task."Entry No.");
        Exception.SetRange("Occurrence Date", OccurrenceDate);
        if Exception.FindFirst() then begin
            if Exception.Cancelled then
                exit;
            if Exception."Override Start Time" <> 0T then
                StartTime := Exception."Override Start Time";
            if Exception."Override End Time" <> 0T then
                EndTime := Exception."Override End Time";
            if Exception."Override Start Date" <> 0D then
                StartDate := Exception."Override Start Date";
            if Exception."Override End Date" <> 0D then
                EndDate := Exception."Override End Date";
            if Exception."Has Overrides" then
                IsAllDay := Exception."Override All Day";
        end;
        if IsAllDay then begin
            StartDateTime := CreateDateTime(StartDate, 000000T);
            EndDate := CalcDate('<1D>', EndDate);
            EndDateTime := CreateDateTime(EndDate, 000000T);
        end else begin
            StartDateTime := CreateDateTime(StartDate, StartTime);
            EndDateTime := CreateDateTime(EndDate, EndTime);
        end;
    end;

    local procedure TaskOccursOnDate(Task: Record "Calendar Task"; OccurrenceDate: Date): Boolean
    var
        DaysFromStart: Integer;
        MonthsFromStart: Integer;
    begin
        if (OccurrenceDate < Task."Start Date") or ((Task."Recurrence Until" <> 0D) and (OccurrenceDate > Task."Recurrence Until")) then
            exit(false);
        case Task."Recurrence Type" of
            Task."Recurrence Type"::None:
                exit(OccurrenceDate = Task."Start Date");
            Task."Recurrence Type"::Daily:
                begin
                    DaysFromStart := OccurrenceDate - Task."Start Date";
                    exit(DaysFromStart mod Task."Recurrence Interval" = 0);
                end;
            Task."Recurrence Type"::Weekly:
                begin
                    DaysFromStart := OccurrenceDate - Task."Start Date";
                    exit((Date2DWY(OccurrenceDate, 1) = Date2DWY(Task."Start Date", 1)) and
                         ((DaysFromStart div 7) mod Task."Recurrence Interval" = 0));
                end;
            Task."Recurrence Type"::Monthly:
                begin
                    if Date2DMY(OccurrenceDate, 1) <> Date2DMY(Task."Start Date", 1) then
                        exit(false);
                    MonthsFromStart := (Date2DMY(OccurrenceDate, 3) - Date2DMY(Task."Start Date", 3)) * 12 +
                                       Date2DMY(OccurrenceDate, 2) - Date2DMY(Task."Start Date", 2);
                    exit(MonthsFromStart mod Task."Recurrence Interval" = 0);
                end;
        end;
        exit(false);
    end;

    local procedure AvailabilityOccursOnDate(Availability: Record "Calendar Availability"; OccurrenceDate: Date): Boolean
    var
        WeekStart: Date;
        ValidWeekStart: Date;
        WeekDistance: Integer;
    begin
        if OccurrenceDate < Availability."Valid From" then
            exit(false);
        if (Availability."Valid Until" <> 0D) and (OccurrenceDate > Availability."Valid Until") then
            exit(false);
        if (Date2DWY(OccurrenceDate, 1) - 1) <> Availability."Day Of Week" then
            exit(false);
        ValidWeekStart := CalcDate('<-CW>', Availability."Valid From");
        WeekStart := CalcDate('<-CW>', OccurrenceDate);
        WeekDistance := (WeekStart - ValidWeekStart) div 7;
        exit(WeekDistance mod Availability."Recurrence Interval" = 0);
    end;

    local procedure AddTaskOccurrence(var Tasks: JsonArray; Task: Record "Calendar Task"; OccurrenceDate: Date)
    var
        Exception: Record "Calendar Recurrence Exception";
        TaskJson: JsonObject;
        StartDate: Date;
        EndDate: Date;
        StartTime: Time;
        EndTime: Time;
        OccurrenceEndDate: Date;
        DateOffset: Integer;
        IsAllDay: Boolean;
        PriorityText: Text;
        AllowsOverlap: Boolean;
        DisplayDescription: Text;
    begin
        StartDate := OccurrenceDate;
        DateOffset := Task."End Date" - Task."Start Date";
        EndDate := OccurrenceDate;
        if DateOffset <> 0 then
            EndDate := CalcDate(StrSubstNo('<%1D>', DateOffset), OccurrenceDate);
        StartTime := Task."Start Time";
        EndTime := Task."End Time";
        IsAllDay := Task."All Day";
        PriorityText := Format(Task.Priority);
        AllowsOverlap := Task."Allow Overlap";
        DisplayDescription := Task.Description;
        Exception.SetRange("Calendar No.", Task."Calendar No.");
        Exception.SetRange("Source Type", Exception."Source Type"::Task);
        Exception.SetRange("Source Entry No.", Task."Entry No.");
        Exception.SetRange("Occurrence Date", OccurrenceDate);
        if Exception.FindFirst() then begin
            if Exception.Cancelled then
                exit;
            if Exception."Override Start Date" <> 0D then
                StartDate := Exception."Override Start Date";
            if Exception."Override End Date" <> 0D then
                EndDate := Exception."Override End Date";
            if Exception."Override Start Time" <> 0T then
                StartTime := Exception."Override Start Time";
            if Exception."Override End Time" <> 0T then
                EndTime := Exception."Override End Time";
            if Exception."Has Overrides" then begin
                IsAllDay := Exception."Override All Day";
                PriorityText := Format(Exception."Override Priority");
                AllowsOverlap := Exception."Override Allow Overlap";
                if Exception."Override Description" <> '' then
                    DisplayDescription := Exception."Override Description";
            end;
        end;
        OccurrenceEndDate := EndDate;
        if (OccurrenceEndDate < StartDate) or (StartDate = 0D) then
            exit;
        if (StartDate > Task."Recurrence Until") and (Task."Recurrence Until" <> 0D) then
            exit;

        TaskJson.Add('id', StrSubstNo('%1-%2', Task."Entry No.", Format(OccurrenceDate, 0, 9)));
        TaskJson.Add('entryNo', Task."Entry No.");
        TaskJson.Add('occurrenceDate', Format(OccurrenceDate, 0, 9));
        TaskJson.Add('description', DisplayDescription);
        TaskJson.Add('seriesStartDate', Format(Task."Start Date", 0, 9));
        TaskJson.Add('seriesEndDate', Format(Task."End Date", 0, 9));
        TaskJson.Add('startDate', Format(StartDate, 0, 9));
        TaskJson.Add('startTime', Format(StartTime, 0, 9));
        TaskJson.Add('endDate', Format(EndDate, 0, 9));
        TaskJson.Add('endTime', Format(EndTime, 0, 9));
        TaskJson.Add('allDay', IsAllDay);
        TaskJson.Add('priority', PriorityText);
        TaskJson.Add('allowOverlap', AllowsOverlap);
        TaskJson.Add('recurrenceType', Format(Task."Recurrence Type"));
        TaskJson.Add('recurrenceInterval', Task."Recurrence Interval");
        TaskJson.Add('recurrenceUntil', Format(Task."Recurrence Until", 0, 9));
        TaskJson.Add('timeZoneId', Task."Time Zone ID");
        Tasks.Add(TaskJson);
    end;

    local procedure AddAvailabilityOccurrence(var AvailabilityItems: JsonArray; Availability: Record "Calendar Availability"; OccurrenceDate: Date)
    var
        Exception: Record "Calendar Recurrence Exception";
        AvailabilityJson: JsonObject;
        StartTime: Time;
        EndTime: Time;
        IsAvailable: Boolean;
    begin
        StartTime := Availability."Start Time";
        EndTime := Availability."End Time";
        IsAvailable := Availability.Available;
        Exception.SetRange("Calendar No.", Availability."Calendar No.");
        Exception.SetRange("Source Type", Exception."Source Type"::Availability);
        Exception.SetRange("Source Entry No.", Availability."Entry No.");
        Exception.SetRange("Occurrence Date", OccurrenceDate);
        if Exception.FindFirst() then begin
            if Exception.Cancelled then
                exit;
            if Exception."Override Start Time" <> 0T then
                StartTime := Exception."Override Start Time";
            if Exception."Override End Time" <> 0T then
                EndTime := Exception."Override End Time";
        end;
        AvailabilityJson.Add('entryNo', Availability."Entry No.");
        AvailabilityJson.Add('date', Format(OccurrenceDate, 0, 9));
        AvailabilityJson.Add('description', Availability.Description);
        AvailabilityJson.Add('startTime', Format(StartTime, 0, 9));
        AvailabilityJson.Add('endTime', Format(EndTime, 0, 9));
        AvailabilityJson.Add('available', IsAvailable);
        AvailabilityJson.Add('allDay', Availability."All Day");
        AvailabilityItems.Add(AvailabilityJson);
    end;

    local procedure CreateTaskFromJson(CalendarNo: Code[20]; Request: JsonObject)
    var
        Task: Record "Calendar Task";
    begin
        Task.Init();
        Task.Validate("Calendar No.", CalendarNo);
        ApplyTaskFields(Task, Request);
        Task."Series ID" := CreateGuid();
        Task.Insert(true);
    end;

    local procedure UpdateTaskFromJson(CalendarNo: Code[20]; Request: JsonObject)
    var
        Task: Record "Calendar Task";
        EntryNo: Integer;
    begin
        EntryNo := GetInteger(Request, 'entryNo');
        if not Task.Get(EntryNo) then
            Error('The selected task no longer exists.');
        if Task."Calendar No." <> CalendarNo then
            Error('The selected task belongs to another calendar.');
        ApplyTaskFields(Task, Request);
        Task.Modify(true);
    end;

    local procedure DeleteTaskFromJson(CalendarNo: Code[20]; Request: JsonObject)
    var
        Task: Record "Calendar Task";
        EntryNo: Integer;
    begin
        EntryNo := GetInteger(Request, 'entryNo');
        if not Task.Get(EntryNo) then
            Error('The selected task no longer exists.');
        if Task."Calendar No." <> CalendarNo then
            Error('The selected task belongs to another calendar.');
        Task.Delete(true);
    end;

    local procedure ApplyTaskFields(var Task: Record "Calendar Task"; Request: JsonObject)
    var
        ValueText: Text;
        ValueBoolean: Boolean;
        ValueInteger: Integer;
        ValueDate: Date;
        ValueTime: Time;
    begin
        Task.Validate(Description, GetText(Request, 'description'));
        if not Evaluate(ValueDate, GetText(Request, 'startDate'), 9) then
            Error('The task start date is invalid.');
        Task.Validate("Start Date", ValueDate);
        if not Evaluate(ValueDate, GetText(Request, 'endDate'), 9) then
            Error('The task end date is invalid.');
        Task.Validate("End Date", ValueDate);
        if not Evaluate(ValueBoolean, GetBooleanText(Request, 'allDay')) then
            Error('The all-day value is invalid.');
        Task.Validate("All Day", ValueBoolean);
        if not Evaluate(ValueTime, GetText(Request, 'startTime'), 9) then
            Error('The task start time is invalid.');
        Task.Validate("Start Time", ValueTime);
        if not Evaluate(ValueTime, GetText(Request, 'endTime'), 9) then
            Error('The task end time is invalid.');
        Task.Validate("End Time", ValueTime);
        ValueText := GetText(Request, 'priority');
        if ValueText = '' then
            Error('A task priority is required.');
        if not Evaluate(Task.Priority, ValueText) then
            Error('The task priority is invalid.');
        if not Evaluate(ValueBoolean, GetBooleanText(Request, 'allowOverlap')) then
            Error('The allowOverlap value is invalid.');
        Task.Validate("Allow Overlap", ValueBoolean);
        ValueText := GetText(Request, 'recurrenceType');
        if ValueText = '' then
            ValueText := 'None';
        if not Evaluate(Task."Recurrence Type", ValueText) then
            Error('The recurrence type is invalid.');
        ValueInteger := GetInteger(Request, 'recurrenceInterval');
        if ValueInteger < 1 then
            ValueInteger := 1;
        Task.Validate("Recurrence Interval", ValueInteger);
        ValueText := GetText(Request, 'recurrenceUntil');
        if ValueText <> '' then begin
            if not Evaluate(ValueDate, ValueText, 9) then
                Error('The recurrence end date is invalid.');
            Task.Validate("Recurrence Until", ValueDate);
        end else
            Task.Validate("Recurrence Until", 0D);
        Task.Validate("Time Zone ID", CopyStr(GetText(Request, 'timeZoneId'), 1, MaxStrLen(Task."Time Zone ID")));
    end;

    local procedure SaveOccurrenceException(CalendarNo: Code[20]; Request: JsonObject; CancelOccurrence: Boolean)
    var
        Exception: Record "Calendar Recurrence Exception";
        Task: Record "Calendar Task";
        EntryNo: Integer;
        OccurrenceDate: Date;
        DateText: Text;
        ValueTime: Time;
        ValueDate: Date;
        ValueBoolean: Boolean;
        OccurrenceTask: Record "Calendar Task";
        ValueText: Text;
    begin
        EntryNo := GetInteger(Request, 'entryNo');
        if not Task.Get(EntryNo) then
            Error('The selected task no longer exists.');
        if Task."Calendar No." <> CalendarNo then
            Error('The selected task belongs to another calendar.');
        DateText := GetText(Request, 'occurrenceDate');
        if not Evaluate(OccurrenceDate, DateText, 9) then
            Error('The occurrence date is invalid.');
        Exception.SetRange("Calendar No.", CalendarNo);
        Exception.SetRange("Source Type", Exception."Source Type"::Task);
        Exception.SetRange("Source Entry No.", EntryNo);
        Exception.SetRange("Occurrence Date", OccurrenceDate);
        if not Exception.FindFirst() then begin
            Exception.Init();
            Exception.Validate("Calendar No.", CalendarNo);
            Exception.Validate("Source Type", Exception."Source Type"::Task);
            Exception.Validate("Source Entry No.", EntryNo);
            Exception.Validate("Occurrence Date", OccurrenceDate);
        end;
        Exception.Cancelled := CancelOccurrence;
        if not CancelOccurrence then begin
            Exception.Cancelled := false;
            Exception."Has Overrides" := true;
            Exception."Override Description" := CopyStr(GetText(Request, 'description'), 1, MaxStrLen(Exception."Override Description"));
            DateText := GetText(Request, 'startDate');
            if not Evaluate(Exception."Override Start Date", DateText, 9) then
                Error('The occurrence start date is invalid.');
            DateText := GetText(Request, 'endDate');
            if not Evaluate(Exception."Override End Date", DateText, 9) then
                Error('The occurrence end date is invalid.');
            if not Evaluate(ValueTime, GetText(Request, 'startTime'), 9) then
                Error('The occurrence start time is invalid.');
            Exception."Override Start Time" := ValueTime;
            if not Evaluate(ValueTime, GetText(Request, 'endTime'), 9) then
                Error('The occurrence end time is invalid.');
            Exception."Override End Time" := ValueTime;
            if not Evaluate(ValueBoolean, GetBooleanText(Request, 'allDay')) then
                Error('The occurrence all-day value is invalid.');
            Exception."Override All Day" := ValueBoolean;
            ValueText := GetText(Request, 'priority');
            if not Evaluate(Exception."Override Priority", ValueText) then
                Error('The occurrence priority is invalid.');
            if not Evaluate(ValueBoolean, GetBooleanText(Request, 'allowOverlap')) then
                Error('The occurrence overlap setting is invalid.');
            Exception."Override Allow Overlap" := ValueBoolean;

            OccurrenceTask := Task;
            if not Evaluate(ValueDate, GetText(Request, 'startDate'), 9) then
                Error('The occurrence start date is invalid.');
            OccurrenceTask."Start Date" := ValueDate;
            if not Evaluate(ValueDate, GetText(Request, 'endDate'), 9) then
                Error('The occurrence end date is invalid.');
            OccurrenceTask."End Date" := ValueDate;
            OccurrenceTask."Start Time" := Exception."Override Start Time";
            OccurrenceTask."End Time" := Exception."Override End Time";
            OccurrenceTask."All Day" := Exception."Override All Day";
            OccurrenceTask.Priority := Exception."Override Priority";
            OccurrenceTask."Allow Overlap" := Exception."Override Allow Overlap";
            OccurrenceTask."Recurrence Type" := OccurrenceTask."Recurrence Type"::None;
            OccurrenceTask."Recurrence Until" := 0D;
            OccurrenceTask."Recurrence Interval" := 1;
            ValidateTask(OccurrenceTask, Task."Entry No.");
        end;
        if Exception."Entry No." = 0 then
            Exception.Insert(true)
        else
            Exception.Modify(true);
    end;

    local procedure WriteAudit(CalendarNo: Code[20]; RecordTypeText: Text; RecordNo: Integer; ActionText: Text; BeforeText: Text; AfterText: Text)
    var
        Audit: Record "Calendar Audit Entry";
    begin
        Audit.Init();
        Audit."Calendar No." := CalendarNo;
        if not Evaluate(Audit."Record Type", RecordTypeText) then
            Error('Invalid audit record type.');
        Audit."Record No." := RecordNo;
        if not Evaluate(Audit.Action, ActionText) then
            Error('Invalid audit action.');
        Audit."Changed At" := CurrentDateTime();
        Audit."User ID" := CopyStr(UserId(), 1, MaxStrLen(Audit."User ID"));
        Audit."Before Value" := CopyStr(BeforeText, 1, MaxStrLen(Audit."Before Value"));
        Audit."After Value" := CopyStr(AfterText, 1, MaxStrLen(Audit."After Value"));
        Audit.Insert(true);
    end;

    local procedure CalendarSnapshot(Calendar: Record "Calendar Header"): Text
    var
        Json: JsonObject;
        Result: Text;
    begin
        Json.Add('no', Calendar."No.");
        Json.Add('name', Calendar.Name);
        Json.Add('weekStartsOn', Format(Calendar."Week Starts On"));
        Json.Add('defaultView', Format(Calendar."Default View"));
        Json.Add('theme', Format(Calendar.Theme));
        Json.Add('timeZoneId', Calendar."Time Zone ID");
        Json.WriteTo(Result);
        exit(Result);
    end;

    local procedure TaskSnapshot(Task: Record "Calendar Task"): Text
    var
        Json: JsonObject;
        Result: Text;
    begin
        Json.Add('entryNo', Task."Entry No.");
        Json.Add('calendarNo', Task."Calendar No.");
        Json.Add('description', Task.Description);
        Json.Add('startDate', Format(Task."Start Date", 0, 9));
        Json.Add('startTime', Format(Task."Start Time", 0, 9));
        Json.Add('endDate', Format(Task."End Date", 0, 9));
        Json.Add('endTime', Format(Task."End Time", 0, 9));
        Json.Add('allDay', Task."All Day");
        Json.Add('priority', Format(Task.Priority));
        Json.Add('allowOverlap', Task."Allow Overlap");
        Json.Add('recurrenceType', Format(Task."Recurrence Type"));
        Json.Add('recurrenceUntil', Format(Task."Recurrence Until", 0, 9));
        Json.WriteTo(Result);
        exit(Result);
    end;

    local procedure AvailabilitySnapshot(Availability: Record "Calendar Availability"): Text
    var
        Json: JsonObject;
        Result: Text;
    begin
        Json.Add('entryNo', Availability."Entry No.");
        Json.Add('calendarNo', Availability."Calendar No.");
        Json.Add('description', Availability.Description);
        Json.Add('dayOfWeek', Format(Availability."Day Of Week"));
        Json.Add('startTime', Format(Availability."Start Time", 0, 9));
        Json.Add('endTime', Format(Availability."End Time", 0, 9));
        Json.Add('validFrom', Format(Availability."Valid From", 0, 9));
        Json.Add('validUntil', Format(Availability."Valid Until", 0, 9));
        Json.Add('available', Availability.Available);
        Json.WriteTo(Result);
        exit(Result);
    end;

    local procedure ExceptionSnapshot(Exception: Record "Calendar Recurrence Exception"): Text
    var
        Json: JsonObject;
        Result: Text;
    begin
        Json.Add('entryNo', Exception."Entry No.");
        Json.Add('calendarNo', Exception."Calendar No.");
        Json.Add('sourceType', Format(Exception."Source Type"));
        Json.Add('sourceEntryNo', Exception."Source Entry No.");
        Json.Add('occurrenceDate', Format(Exception."Occurrence Date", 0, 9));
        Json.Add('cancelled', Exception.Cancelled);
        Json.Add('hasOverrides', Exception."Has Overrides");
        Json.Add('overrideDescription', Exception."Override Description");
        Json.Add('overrideStartDate', Format(Exception."Override Start Date", 0, 9));
        Json.Add('overrideEndDate', Format(Exception."Override End Date", 0, 9));
        Json.Add('overrideStartTime', Format(Exception."Override Start Time", 0, 9));
        Json.Add('overrideEndTime', Format(Exception."Override End Time", 0, 9));
        Json.Add('overrideAllDay', Exception."Override All Day");
        Json.Add('overridePriority', Format(Exception."Override Priority"));
        Json.Add('overrideAllowOverlap', Exception."Override Allow Overlap");
        Json.WriteTo(Result);
        exit(Result);
    end;

    local procedure GetText(Json: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        if not Json.Get(Name, Token) then
            exit('');
        if Token.IsValue() then
            exit(Token.AsValue().AsText());
        exit('');
    end;

    local procedure GetBooleanText(Json: JsonObject; Name: Text): Text
    var
        Token: JsonToken;
    begin
        if not Json.Get(Name, Token) then
            exit('invalid');
        if not Token.IsValue() then
            exit('invalid');
        if Token.AsValue().AsBoolean() then
            exit('true');
        exit('false');
    end;

    local procedure GetInteger(Json: JsonObject; Name: Text): Integer
    var
        Token: JsonToken;
    begin
        if not Json.Get(Name, Token) then
            Error('The request is missing %1.', Name);
        if not Token.IsValue() then
            Error('The request field %1 must be a value.', Name);
        exit(Token.AsValue().AsInteger());
    end;
}
