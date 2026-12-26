namespace DefaultPublisher.DragNDrop;

page 50100 "Calendar List"
{
    Caption = 'Calendars';
    PageType = List;
    SourceTable = "Calendar Header";
    UsageCategory = Lists;
    ApplicationArea = All;
    CardPageId = "Calendar Card";
    ContextSensitiveHelpPage = 'calendar-list.html';

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("No."; Rec."No.")
                {
                    ApplicationArea = All;
                }
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                }
                field("Default View"; Rec."Default View")
                {
                    ApplicationArea = All;
                }
                field(Theme; Rec.Theme)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(OpenCalendar)
            {
                ApplicationArea = All;
                Caption = 'Open Calendar';
                Image = Calendar;
                RunObject = page "Calendar View";
                RunPageLink = "No." = field("No.");
            }
            action(ViewHistory)
            {
                ApplicationArea = All;
                Caption = 'Audit History';
                Image = History;

                trigger OnAction()
                var
                    AuditEntry: Record "Calendar Audit Entry";
                begin
                    AuditEntry.SetRange("Calendar No.", Rec."No.");
                    Page.Run(Page::"Calendar Audit List", AuditEntry);
                end;
            }
        }
    }
}
