namespace DefaultPublisher.DragNDrop;

permissionset 50101 "CALENDAR VIEWER"
{
    Assignable = true;
    Caption = 'Calendar Viewer';

    Permissions =
        tabledata "Calendar Header" = R,
        tabledata "Calendar Task" = R,
        tabledata "Calendar Availability" = R,
        tabledata "Calendar Recurrence Exception" = R,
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
