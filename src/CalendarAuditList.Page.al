namespace DefaultPublisher.DragNDrop;

page 50103 "Calendar Audit List"
{
    Caption = 'Calendar Audit History';
    PageType = List;
    SourceTable = "Calendar Audit Entry";
    SourceTableView = sorting("Changed At") order(descending);
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    UsageCategory = History;
    ApplicationArea = All;
    ContextSensitiveHelpPage = 'calendar-audit-history.html';

    layout
    {
        area(Content)
        {
            repeater(History)
            {
                field("Changed At"; Rec."Changed At")
                {
                    ApplicationArea = All;
                }
                field("Calendar No."; Rec."Calendar No.")
                {
                    ApplicationArea = All;
                }
                field("Record Type"; Rec."Record Type")
                {
                    ApplicationArea = All;
                }
                field("Record No."; Rec."Record No.")
                {
                    ApplicationArea = All;
                }
                field(Action; Rec.Action)
                {
                    ApplicationArea = All;
                }
                field("User ID"; Rec."User ID")
                {
                    ApplicationArea = All;
                }
                field("Before Value"; Rec."Before Value")
                {
                    ApplicationArea = All;
                }
                field("After Value"; Rec."After Value")
                {
                    ApplicationArea = All;
                }
            }
        }
    }
}
