namespace DefaultPublisher.DragNDrop;

page 50108 "Calendar Role Center"
{
    Caption = 'Calendar Role Center';
    PageType = RoleCenter;
    ApplicationArea = All;
    ContextSensitiveHelpPage = 'calendar-role-center.html';

    layout
    {
        area(RoleCenter)
        {
            part(TaskCues; "Calendar Task Cues")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Embedding)
        {
            action(Calendars)
            {
                ApplicationArea = All;
                Caption = 'Calendars';
                Image = Calendar;
                RunObject = page "Calendar List";
            }
            action(OpenCalendarTasks)
            {
                ApplicationArea = All;
                Caption = 'Calendar Tasks';
                Image = Task;
                RunObject = page "Calendar Task List";
            }
            action(AuditHistory)
            {
                ApplicationArea = All;
                Caption = 'Calendar Audit History';
                Image = History;
                RunObject = page "Calendar Audit List";
            }
        }
    }
}
