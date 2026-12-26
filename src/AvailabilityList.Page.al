namespace DefaultPublisher.DragNDrop;

page 50104 "Calendar Availability List"
{
    Caption = 'Availability Intervals';
    PageType = ListPart;
    SourceTable = "Calendar Availability";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;
    ContextSensitiveHelpPage = 'calendar-availability.html';

    layout
    {
        area(Content)
        {
            repeater(Intervals)
            {
                field(Description; Rec.Description)
                {
                    ApplicationArea = All;
                }
                field("Day Of Week"; Rec."Day Of Week")
                {
                    ApplicationArea = All;
                }
                field("All Day"; Rec."All Day")
                {
                    ApplicationArea = All;
                }
                field("Start Time"; Rec."Start Time")
                {
                    ApplicationArea = All;
                }
                field("End Time"; Rec."End Time")
                {
                    ApplicationArea = All;
                }
                field("Valid From"; Rec."Valid From")
                {
                    ApplicationArea = All;
                }
                field("Valid Until"; Rec."Valid Until")
                {
                    ApplicationArea = All;
                }
                field("Recurrence Interval"; Rec."Recurrence Interval")
                {
                    ApplicationArea = All;
                }
                field(Available; Rec.Available)
                {
                    ApplicationArea = All;
                }
            }
        }
    }
}
