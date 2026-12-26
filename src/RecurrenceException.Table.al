namespace DefaultPublisher.DragNDrop;

table 50104 "Calendar Recurrence Exception"
{
    Caption = 'Calendar Recurrence Exception';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
            DataClassification = CustomerContent;
        }
        field(2; "Calendar No."; Code[20])
        {
            Caption = 'Calendar No.';
            TableRelation = "Calendar Header"."No.";
            DataClassification = CustomerContent;
        }
        field(3; "Source Type"; Option)
        {
            Caption = 'Source Type';
            OptionMembers = Task,Availability;
            OptionCaption = 'Task,Availability';
            DataClassification = CustomerContent;
        }
        field(4; "Source Entry No."; Integer)
        {
            Caption = 'Source Entry No.';
            DataClassification = CustomerContent;
        }
        field(5; "Occurrence Date"; Date)
        {
            Caption = 'Occurrence Date';
            DataClassification = CustomerContent;
        }
        field(6; Cancelled; Boolean)
        {
            Caption = 'Cancelled';
            DataClassification = CustomerContent;
        }
        field(7; "Override Start Date"; Date)
        {
            Caption = 'Override Start Date';
            DataClassification = CustomerContent;
        }
        field(8; "Override Start Time"; Time)
        {
            Caption = 'Override Start Time';
            DataClassification = CustomerContent;
        }
        field(9; "Override End Date"; Date)
        {
            Caption = 'Override End Date';
            DataClassification = CustomerContent;
        }
        field(10; "Override End Time"; Time)
        {
            Caption = 'Override End Time';
            DataClassification = CustomerContent;
        }
        field(11; "Override Description"; Text[100])
        {
            Caption = 'Override Description';
            DataClassification = CustomerContent;
        }
        field(12; "Has Overrides"; Boolean)
        {
            Caption = 'Has Overrides';
            DataClassification = CustomerContent;
        }
        field(13; "Override All Day"; Boolean)
        {
            Caption = 'Override All Day';
            DataClassification = CustomerContent;
        }
        field(14; "Override Priority"; Option)
        {
            Caption = 'Override Priority';
            OptionMembers = Low,Normal,High,Urgent;
            OptionCaption = 'Low,Normal,High,Urgent';
            DataClassification = CustomerContent;
        }
        field(15; "Override Allow Overlap"; Boolean)
        {
            Caption = 'Override Allow Overlap';
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(SourceOccurrence; "Calendar No.", "Source Type", "Source Entry No.", "Occurrence Date")
        {
            Unique = true;
        }
    }

    trigger OnInsert()
    begin
        CalendarManagement.LogExceptionInsert(Rec);
    end;

    trigger OnModify()
    begin
        CalendarManagement.LogExceptionModify(xRec, Rec);
    end;

    trigger OnDelete()
    begin
        CalendarManagement.LogExceptionDelete(Rec);
    end;

    var
        CalendarManagement: Codeunit "Calendar Management";
}
