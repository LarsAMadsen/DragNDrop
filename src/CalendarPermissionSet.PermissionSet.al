namespace DefaultPublisher.DragNDrop;

permissionset 50100 "CALENDAR USER"
{
    Assignable = true;
    Caption = 'Calendar User';

    Permissions =
        tabledata "Calendar Header" = RIMD,
        tabledata "Calendar Task" = RIMD,
        tabledata "Calendar Availability" = RIMD,
        tabledata "Calendar Recurrence Exception" = RIMD,
        tabledata "Calendar Audit Entry" = R,
        page "Calendar List" = X,
        page "Calendar Card" = X,
        page "Calendar View" = X,
        page "Calendar Audit List" = X,
        page "Calendar Availability List" = X,
        page "Calendar Task List" = X,
        page "Calendar Task Cues" = X,
        page "Calendar Role Center" = X,
        codeunit "Calendar Management" = X;
}
