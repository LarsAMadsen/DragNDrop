namespace DefaultPublisher.DragNDrop;

table 50100 "Calendar Header"
{
    Caption = 'Calendar';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "No."; Code[20])
        {
            Caption = 'No.';
            DataClassification = CustomerContent;
        }
        field(2; Name; Text[100])
        {
            Caption = 'Name';
            DataClassification = CustomerContent;
        }
        field(3; "Week Starts On"; Option)
        {
            Caption = 'Week Starts On';
            OptionMembers = Monday,Sunday;
            OptionCaption = 'Monday,Sunday';
            DataClassification = CustomerContent;
        }
        field(4; "Default View"; Option)
        {
            Caption = 'Default View';
            OptionMembers = Week,Month,Day;
            OptionCaption = 'Week,Month,Day';
            DataClassification = CustomerContent;
        }
        field(5; Theme; Option)
        {
            Caption = 'Theme';
            OptionMembers = BusinessCentral,Light,Dark;
            OptionCaption = 'Business Central,Light,Dark';
            DataClassification = CustomerContent;
        }
        field(6; "Time Zone ID"; Text[80])
        {
            Caption = 'Time Zone ID';
            DataClassification = CustomerContent;
        }
        field(7; "Show Week Numbers"; Boolean)
        {
            Caption = 'Show Week Numbers';
            DataClassification = CustomerContent;
        }
        field(8; "Show Axis Labels"; Boolean)
        {
            Caption = 'Show Axis Labels';
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "No.")
        {
            Clustered = true;
        }
    }

    trigger OnInsert()
    begin
        CalendarManagement.ValidateCalendar(Rec);
        CalendarManagement.LogCalendarInsert(Rec);
    end;

    trigger OnModify()
    begin
        CalendarManagement.ValidateCalendar(Rec);
        CalendarManagement.LogCalendarModify(xRec, Rec);
    end;

    trigger OnDelete()
    begin
        CalendarManagement.DeleteCalendarChildren(Rec."No.");
        CalendarManagement.LogCalendarDelete(Rec);
    end;

    var
        CalendarManagement: Codeunit "Calendar Management";
}
