namespace DefaultPublisher.DragNDrop;

page 50102 "Calendar View"
{
    Caption = 'Calendar';
    PageType = Card;
    SourceTable = "Calendar Header";
    Editable = false;
    ApplicationArea = All;
    ContextSensitiveHelpPage = 'calendar-view.html';

    layout
    {
        area(Content)
        {
            usercontrol(Calendar; CalendarControlAddIn)
            {
                ApplicationArea = All;

                trigger ControlAddInReady()
                begin
                    InitializePeriod();
                    SendSnapshot();
                end;

                trigger CalendarAction(Payload: Text)
                var
                    Request: JsonObject;
                    Token: JsonToken;
                    ActionName: Text;
                begin
                    if not Request.ReadFrom(Payload) then
                        Error('The calendar request is not valid JSON.');
                    if not Request.Get('action', Token) then
                        Error('The calendar request is missing its action.');
                    ActionName := Token.AsValue().AsText();
                    if ActionName = 'navigate' then
                        UpdatePeriod(Request)
                    else
                        CalendarManagement.HandleAction(Rec."No.", Payload);
                    SendSnapshot();
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        InitializePeriod();
    end;

    var
        CalendarManagement: Codeunit "Calendar Management";
        PeriodStart: Date;
        PeriodEnd: Date;
        CurrentView: Text[10];

    local procedure InitializePeriod()
    var
        CurrentDate: Date;
    begin
        CurrentView := Format(Rec."Default View");
        if CurrentView = '' then
            CurrentView := 'Week';
        CurrentDate := Today();
        case CurrentView of
            'Month':
                begin
                    PeriodStart := CalcDate('<-CM>', CurrentDate);
                    PeriodEnd := CalcDate('<CM>', CurrentDate);
                end;
            'Day':
                begin
                    PeriodStart := CurrentDate;
                    PeriodEnd := CurrentDate;
                end;
            else begin
                PeriodStart := CalcDate('<-CW>', CurrentDate);
                PeriodEnd := CalcDate('<CW>', CurrentDate);
            end;
        end;
    end;

    local procedure UpdatePeriod(Request: JsonObject)
    var
        Token: JsonToken;
        NewDate: Date;
        DateText: Text;
    begin
        if Request.Get('view', Token) then
            CurrentView := CopyStr(Token.AsValue().AsText(), 1, MaxStrLen(CurrentView));
        if Request.Get('startDate', Token) then begin
            DateText := Token.AsValue().AsText();
            if not Evaluate(NewDate, DateText, 9) then
                Error('The calendar start date is invalid.');
            PeriodStart := NewDate;
        end;
        if Request.Get('endDate', Token) then begin
            DateText := Token.AsValue().AsText();
            if not Evaluate(PeriodEnd, DateText, 9) then
                Error('The calendar end date is invalid.');
        end else
            PeriodEnd := PeriodStart;
        if PeriodEnd < PeriodStart then
            Error('The calendar end date cannot be before its start date.');
        if PeriodEnd - PeriodStart > 42 then
            Error('A calendar view cannot request more than 43 days at a time.');
    end;

    local procedure SendSnapshot()
    begin
        if (PeriodStart = 0D) or (PeriodEnd = 0D) then
            InitializePeriod();
        CurrPage.Calendar.SetSnapshot(CalendarManagement.BuildSnapshot(Rec."No.", PeriodStart, PeriodEnd, CurrentView));
    end;
}
