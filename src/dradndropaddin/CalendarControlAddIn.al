namespace DefaultPublisher.DragNDrop;

controladdin CalendarControlAddIn
{
    Scripts = 'src/dradndropaddin/js/calendar.js';
    StyleSheets = 'src/dradndropaddin/css/calendar.css';
    RequestedHeight = 760;
    MinimumHeight = 520;
    RequestedWidth = 1200;
    MinimumWidth = 640;
    HorizontalStretch = true;
    VerticalStretch = true;

    procedure SetSnapshot(Snapshot: Text);
    event ControlAddInReady();
    event CalendarAction(Payload: Text);
}
