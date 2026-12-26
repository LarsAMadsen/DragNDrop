namespace DefaultPublisher.DragNDrop;

codeunit 50105 "Calendar Setup Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
        EnsureDefaultCalendar();
    end;

    procedure EnsureDefaultCalendar()
    var
        Calendar: Record "Calendar Header";
        WeekStart: Date;
    begin
        if not Calendar.Get('DEFAULT') then begin
            Calendar.Init();
            Calendar."No." := 'DEFAULT';
            Calendar.Name := 'Default Calendar';
            Calendar."Week Starts On" := Calendar."Week Starts On"::Monday;
            Calendar."Default View" := Calendar."Default View"::Week;
            Calendar.Theme := Calendar.Theme::BusinessCentral;
            Calendar."Show Week Numbers" := true;
            Calendar."Show Axis Labels" := true;
            Calendar.Insert(true);
        end;

        WeekStart := CalcDate('<-CW>', WorkDate());
        EnsureWeekdayAvailability(Calendar."No.", 'Monday', WeekStart, true);
        EnsureWeekdayAvailability(Calendar."No.", 'Tuesday', WeekStart, false);
        EnsureWeekdayAvailability(Calendar."No.", 'Wednesday', WeekStart, false);
        EnsureWeekdayAvailability(Calendar."No.", 'Thursday', WeekStart, false);
        EnsureWeekdayAvailability(Calendar."No.", 'Friday', WeekStart, false);
    end;

    local procedure EnsureWeekdayAvailability(CalendarNo: Code[20]; DayName: Text; ValidFrom: Date; AllDay: Boolean)
    var
        Availability: Record "Calendar Availability";
    begin
        if not Evaluate(Availability."Day Of Week", DayName) then
            Error('The availability day %1 is invalid.', DayName);
        Availability.SetRange("Calendar No.", CalendarNo);
        Availability.SetRange("Day Of Week", Availability."Day Of Week");
        if Availability.FindFirst() then
            exit;

        Availability.Init();
        Availability.Validate("Calendar No.", CalendarNo);
        if not Evaluate(Availability."Day Of Week", DayName) then
            Error('The availability day %1 is invalid.', DayName);
        Availability.Description := 'Standard availability';
        Availability."Valid From" := ValidFrom;
        Availability."Recurrence Interval" := 1;
        Availability.Available := true;
        Availability."All Day" := AllDay;
        if not AllDay then begin
            Availability."Start Time" := 080000T;
            Availability."End Time" := 170000T;
        end;
        Availability.Insert(true);
    end;
}
