namespace DefaultPublisher.DragNDrop;

page 50107 "Calendar Task List"
{
    Caption = 'Calendar Tasks';
    PageType = List;
    SourceTable = "Calendar Task";
    Editable = false;
    UsageCategory = Lists;
    ApplicationArea = All;
    ContextSensitiveHelpPage = 'calendar-task-list.html';

    layout
    {
        area(Content)
        {
            repeater(Tasks)
            {
                field("Calendar No."; Rec."Calendar No.")
                {
                    ApplicationArea = All;
                }
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                }
                field("Start Date"; Rec."Start Date")
                {
                    ApplicationArea = All;
                }
                field("Start Time"; Rec."Start Time")
                {
                    ApplicationArea = All;
                }
                field("End Date"; Rec."End Date")
                {
                    ApplicationArea = All;
                }
                field("End Time"; Rec."End Time")
                {
                    ApplicationArea = All;
                }
                field("All Day"; Rec."All Day")
                {
                    ApplicationArea = All;
                }
                field(Priority; Rec.Priority)
                {
                    ApplicationArea = All;
                }
                field("Allow Overlap"; Rec."Allow Overlap")
                {
                    ApplicationArea = All;
                }
                field("Recurrence Type"; Rec."Recurrence Type")
                {
                    ApplicationArea = All;
                }
                field("Recurrence Until"; Rec."Recurrence Until")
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

                trigger OnAction()
                var
                    Calendar: Record "Calendar Header";
                begin
                    if not Calendar.Get(Rec."Calendar No.") then
                        Error('The task calendar no longer exists.');
                    Page.Run(Page::"Calendar View", Calendar);
                end;
            }
        }
    }
}
