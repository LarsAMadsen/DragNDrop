namespace DefaultPublisher.DragNDrop;

page 50105 "Calendar Task Cues"
{
    Caption = 'Calendar Tasks';
    PageType = CardPart;
    ApplicationArea = All;
    ContextSensitiveHelpPage = 'calendar-task-cues.html';

    layout
    {
        area(Content)
        {
            cuegroup(CalendarTasks)
            {
                Caption = 'Calendar Tasks';

                field(AllTasks; AllTaskCount)
                {
                    ApplicationArea = All;
                    Caption = 'All Tasks';
                    DrillDown = true;

                    trigger OnDrillDown()
                    begin
                        OpenTaskList(0D, 0D, false, false);
                    end;
                }
                field(TodaysTasks; TodaysTaskCount)
                {
                    ApplicationArea = All;
                    Caption = 'Today';
                    DrillDown = true;

                    trigger OnDrillDown()
                    begin
                        OpenTaskList(0D, 0D, false, true);
                    end;
                }
                field(UpcomingTasks; UpcomingTaskCount)
                {
                    ApplicationArea = All;
                    Caption = 'Upcoming';
                    DrillDown = true;

                    trigger OnDrillDown()
                    begin
                        OpenTaskList(WorkDate(), 0D, false, false);
                    end;
                }
                field(RecurringTasks; RecurringTaskCount)
                {
                    ApplicationArea = All;
                    Caption = 'Recurring';
                    DrillDown = true;

                    trigger OnDrillDown()
                    begin
                        OpenTaskList(0D, 0D, true, false);
                    end;
                }
            }
        }
    }

    trigger OnOpenPage()
    var
        Task: Record "Calendar Task";
    begin
        AllTaskCount := Task.Count();

        Task.SetFilter("Start Date", '..%1', WorkDate());
        Task.SetFilter("End Date", '%1..', WorkDate());
        TodaysTaskCount := Task.Count();

        Task.Reset();
        Task.SetFilter("Start Date", '>=%1', WorkDate());
        UpcomingTaskCount := Task.Count();

        Task.Reset();
        Task.SetFilter("Recurrence Type", '<>%1', Task."Recurrence Type"::None);
        RecurringTaskCount := Task.Count();
    end;

    var
        AllTaskCount: Integer;
        TodaysTaskCount: Integer;
        UpcomingTaskCount: Integer;
        RecurringTaskCount: Integer;

    local procedure OpenTaskList(FromDate: Date; ThroughDate: Date; RecurringOnly: Boolean; TodayOnly: Boolean)
    var
        Task: Record "Calendar Task";
    begin
        if TodayOnly then begin
            Task.SetFilter("Start Date", '..%1', WorkDate());
            Task.SetFilter("End Date", '%1..', WorkDate());
        end else
            if (FromDate <> 0D) and (ThroughDate <> 0D) then
                Task.SetRange("Start Date", FromDate, ThroughDate)
            else
                if FromDate <> 0D then
                    Task.SetFilter("Start Date", '>=%1', FromDate);
        if RecurringOnly then
            Task.SetFilter("Recurrence Type", '<>%1', Task."Recurrence Type"::None);
        Page.Run(Page::"Calendar Task List", Task);
    end;
}
