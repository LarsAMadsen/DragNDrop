namespace DefaultPublisher.DragNDrop;

table 50103 "Calendar Audit Entry"
{
    Caption = 'Calendar Audit Entry';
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
            DataClassification = CustomerContent;
        }
        field(3; "Record Type"; Option)
        {
            Caption = 'Record Type';
            OptionMembers = Calendar,Task,Availability,Exception;
            OptionCaption = 'Calendar,Task,Availability,Exception';
            DataClassification = CustomerContent;
        }
        field(4; "Record No."; Integer)
        {
            Caption = 'Record No.';
            DataClassification = CustomerContent;
        }
        field(5; Action; Option)
        {
            Caption = 'Action';
            OptionMembers = Insert,Modify,Delete;
            OptionCaption = 'Insert,Modify,Delete';
            DataClassification = CustomerContent;
        }
        field(6; "Changed At"; DateTime)
        {
            Caption = 'Changed At';
            DataClassification = CustomerContent;
        }
        field(7; "User ID"; Code[50])
        {
            Caption = 'User ID';
            DataClassification = EndUserIdentifiableInformation;
        }
        field(8; "Before Value"; Text[2048])
        {
            Caption = 'Before Value';
            DataClassification = CustomerContent;
        }
        field(9; "After Value"; Text[2048])
        {
            Caption = 'After Value';
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(CalendarChangedAt; "Calendar No.", "Changed At")
        {
        }
    }

    trigger OnModify()
    begin
        Error('Calendar audit entries cannot be modified.');
    end;

    trigger OnDelete()
    begin
        Error('Calendar audit entries cannot be deleted.');
    end;
}
