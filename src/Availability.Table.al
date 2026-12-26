namespace DefaultPublisher.DragNDrop;

table 50102 "Calendar Availability"
{
    Caption = 'Calendar Availability';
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
        field(4; "Day Of Week"; Option)
        {
            Caption = 'Day Of Week';
            OptionMembers = Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday;
            OptionCaption = 'Monday,Tuesday,Wednesday,Thursday,Friday,Saturday,Sunday';
            DataClassification = CustomerContent;
        }
        field(5; "Start Time"; Time)
        {
            Caption = 'Start Time';
            DataClassification = CustomerContent;
        }
        field(6; "End Time"; Time)
        {
            Caption = 'End Time';
            DataClassification = CustomerContent;
        }
        field(7; "Valid From"; Date)
        {
            Caption = 'Valid From';
            DataClassification = CustomerContent;
        }
        field(8; "Valid Until"; Date)
        {
            Caption = 'Valid Until';
            DataClassification = CustomerContent;
        }
        field(9; "Recurrence Interval"; Integer)
        {
            Caption = 'Recurrence Interval (Weeks)';
            MinValue = 1;
            InitValue = 1;
            DataClassification = CustomerContent;
        }
        field(10; Available; Boolean)
        {
            Caption = 'Available';
            InitValue = true;
            DataClassification = CustomerContent;
        }
        field(11; "Time Zone ID"; Text[80])
        {
            Caption = 'Time Zone ID';
            DataClassification = CustomerContent;
        }
        field(12; "All Day"; Boolean)
        {
            Caption = 'All Day';
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
        key(CalendarDay; "Calendar No.", "Day Of Week", "Start Time")
        {
        }
    }

    trigger OnInsert()
    begin
        CalendarManagement.ValidateAvailability(Rec);
        CalendarManagement.LogAvailabilityInsert(Rec);
    end;

    trigger OnModify()
    begin
        CalendarManagement.ValidateAvailability(Rec);
        CalendarManagement.LogAvailabilityModify(xRec, Rec);
    end;

    trigger OnDelete()
    begin
        CalendarManagement.DeleteAvailabilityExceptions(Rec."Calendar No.", Rec."Entry No.");
        CalendarManagement.LogAvailabilityDelete(Rec);
    end;

    var
        CalendarManagement: Codeunit "Calendar Management";
}
