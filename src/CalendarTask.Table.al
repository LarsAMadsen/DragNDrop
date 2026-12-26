namespace DefaultPublisher.DragNDrop;

table 50101 "Calendar Task"
{
    Caption = 'Calendar Task';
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
        field(3; Description; Text[100])
        {
            Caption = 'Description';
            DataClassification = CustomerContent;
        }
        field(4; "Start Date"; Date)
        {
            Caption = 'Start Date';
            DataClassification = CustomerContent;
        }
        field(5; "Start Time"; Time)
        {
            Caption = 'Start Time';
            DataClassification = CustomerContent;
        }
        field(6; "End Date"; Date)
        {
            Caption = 'End Date';
            DataClassification = CustomerContent;
        }
        field(7; "End Time"; Time)
        {
            Caption = 'End Time';
            DataClassification = CustomerContent;
        }
        field(8; "All Day"; Boolean)
        {
            Caption = 'All Day';
            DataClassification = CustomerContent;
        }
        field(9; Priority; Option)
        {
            Caption = 'Priority';
            OptionMembers = Low,Normal,High,Urgent;
            OptionCaption = 'Low,Normal,High,Urgent';
            DataClassification = CustomerContent;
        }
        field(10; "Allow Overlap"; Boolean)
        {
            Caption = 'Allow Overlap';
            DataClassification = CustomerContent;
        }
        field(11; "Recurrence Type"; Option)
        {
            Caption = 'Recurrence Type';
            OptionMembers = None,Daily,Weekly,Monthly;
            OptionCaption = 'None,Daily,Weekly,Monthly';
            DataClassification = CustomerContent;
        }
        field(12; "Recurrence Interval"; Integer)
        {
            Caption = 'Recurrence Interval';
            MinValue = 1;
            InitValue = 1;
            DataClassification = CustomerContent;
        }
        field(13; "Recurrence Until"; Date)
        {
            Caption = 'Recurrence Until';
            DataClassification = CustomerContent;
        }
        field(14; "Series ID"; Guid)
        {
            Caption = 'Series ID';
            DataClassification = CustomerContent;
        }
        field(15; "Time Zone ID"; Text[80])
        {
            Caption = 'Time Zone ID';
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(CalendarDate; "Calendar No.", "Start Date")
        {
        }
        key(Series; "Series ID", "Start Date")
        {
        }
    }

    trigger OnInsert()
    begin
        CalendarManagement.ValidateTaskInsert(Rec);
        CalendarManagement.LogTaskInsert(Rec);
    end;

    trigger OnModify()
    begin
        CalendarManagement.ValidateTaskModify(Rec);
        CalendarManagement.LogTaskModify(xRec, Rec);
    end;

    trigger OnDelete()
    begin
        CalendarManagement.DeleteTaskExceptions(Rec."Calendar No.", Rec."Entry No.");
        CalendarManagement.LogTaskDelete(Rec);
    end;

    var
        CalendarManagement: Codeunit "Calendar Management";
}
