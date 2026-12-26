namespace DefaultPublisher.DragNDrop;

page 50101 "Calendar Card"
{
    Caption = 'Calendar Setup';
    PageType = Card;
    SourceTable = "Calendar Header";
    UsageCategory = None;
    ApplicationArea = All;
    ContextSensitiveHelpPage = 'calendar-setup.html';

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
                field("No."; Rec."No.")
                {
                    ApplicationArea = All;
                }
                field(Name; Rec.Name)
                {
                    ApplicationArea = All;
                }
                field("Time Zone ID"; Rec."Time Zone ID")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the time zone used for this calendar''s local dates and times.';
                }
            }
            group(Presentation)
            {
                Caption = 'Calendar Presentation';
                field("Week Starts On"; Rec."Week Starts On")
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
                field("Show Week Numbers"; Rec."Show Week Numbers")
                {
                    ApplicationArea = All;
                }
                field("Show Axis Labels"; Rec."Show Axis Labels")
                {
                    ApplicationArea = All;
                }
            }
            part(Availability; "Calendar Availability List")
            {
                ApplicationArea = All;
                SubPageLink = "Calendar No." = field("No.");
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
