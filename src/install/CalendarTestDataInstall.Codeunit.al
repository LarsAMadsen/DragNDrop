namespace DefaultPublisher.DragNDrop;

codeunit 50106 "Calendar Test Data Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        CalendarSetupInstall: Codeunit "Calendar Setup Install";
        WeekStart: Date;
        Tuesday: Date;
    begin
        CalendarSetupInstall.EnsureDefaultCalendar();
        WeekStart := CalcDate('<-CW>', WorkDate());
        Tuesday := CalcDate('<1D>', WeekStart);

        CreateSampleTask('Sample: Planning day', WeekStart, 0T, 0T, true, 'High', false, 'None', 0D);
        CreateSampleTask('Sample: Team check-in', Tuesday, 090000T, 100000T, false, 'Normal', false, 'Weekly', CalcDate('<3W>', Tuesday));
        CreateSampleTask('Sample: Project review', CalcDate('<2D>', WeekStart), 130000T, 140000T, false, 'Urgent', false, 'None', 0D);
        CreateSampleTask('Sample: Focus time', CalcDate('<3D>', WeekStart), 150000T, 160000T, false, 'High', true, 'None', 0D);
    end;

    local procedure CreateSampleTask(Description: Text[100]; StartDate: Date; StartTime: Time; EndTime: Time; AllDay: Boolean; PriorityName: Text; AllowOverlap: Boolean; RecurrenceTypeName: Text; RecurrenceUntil: Date)
    var
        Task: Record "Calendar Task";
    begin
        Task.SetRange("Calendar No.", 'DEFAULT');
        Task.SetRange(Description, Description);
        if Task.FindFirst() then
            exit;

        Task.Init();
        Task.Validate("Calendar No.", 'DEFAULT');
        Task.Validate(Description, Description);
        Task.Validate("Start Date", StartDate);
        Task.Validate("Start Time", StartTime);
        Task.Validate("End Date", StartDate);
        Task.Validate("End Time", EndTime);
        Task.Validate("All Day", AllDay);
        if not Evaluate(Task.Priority, PriorityName) then
            Error('The sample task priority %1 is invalid.', PriorityName);
        Task.Validate("Allow Overlap", AllowOverlap);
        if not Evaluate(Task."Recurrence Type", RecurrenceTypeName) then
            Error('The sample recurrence type %1 is invalid.', RecurrenceTypeName);
        Task.Validate("Recurrence Interval", 1);
        Task.Validate("Recurrence Until", RecurrenceUntil);
        Task."Series ID" := CreateGuid();
        Task.Insert(true);
    end;
}
