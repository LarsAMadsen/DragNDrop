(function () {
    'use strict';

    const root = document.createElement('main');
    root.className = 'calendar-app';
    root.setAttribute('aria-label', 'Calendar');
    root.innerHTML = `
        <header class="calendar-toolbar">
            <div class="toolbar-title">
                <p class="eyebrow">BUSINESS CENTRAL</p>
                <h1 id="period-title">Calendar</h1>
            </div>
            <div class="toolbar-controls">
                <button class="icon-button" id="previous-period" type="button" aria-label="Previous period">‹</button>
                <button class="today-button" id="today" type="button">Today</button>
                <button class="icon-button" id="next-period" type="button" aria-label="Next period">›</button>
                <label class="view-picker"><span class="visually-hidden">Calendar view</span>
                    <select id="view-select"><option value="Week">Week</option><option value="Month">Month</option><option value="Day">Day</option></select>
                </label>
                <button class="primary-button" id="add-task" type="button">＋ <span>New task</span></button>
            </div>
        </header>
        <div id="calendar-message" class="calendar-message" role="status" aria-live="polite"></div>
        <section id="calendar-content" class="calendar-content" aria-live="polite"></section>
        <dialog id="task-dialog" class="task-dialog">
            <form id="task-form" method="dialog">
                <div class="dialog-heading"><div><p class="eyebrow">CALENDAR TASK</p><h2 id="dialog-title">New task</h2></div><button id="close-dialog" class="icon-button" type="button" aria-label="Close">×</button></div>
                <label class="form-field">Title<input name="description" required maxlength="100" autocomplete="off" /></label>
                <div class="form-row"><label class="form-field">Start date<input name="startDate" type="date" required /></label><label class="form-field">End date<input name="endDate" type="date" required /></label></div>
                <label class="check-field"><input name="allDay" type="checkbox" /> All-day task</label>
                <div class="form-row time-fields"><label class="form-field">Start time<input name="startTime" type="time" value="09:00" /></label><label class="form-field">End time<input name="endTime" type="time" value="10:00" /></label></div>
                <div class="form-row"><label class="form-field">Priority<select name="priority"><option>Low</option><option selected>Normal</option><option>High</option><option>Urgent</option></select></label><label class="check-field overlap-field"><input name="allowOverlap" type="checkbox" /> Allow overlap</label></div>
                <div class="form-row recurrence-fields"><label class="form-field">Repeat<select name="recurrenceType"><option>None</option><option>Daily</option><option>Weekly</option><option>Monthly</option></select></label><label class="form-field">Every<input name="recurrenceInterval" type="number" min="1" max="99" value="1" /></label></div>
                <label class="form-field recurrence-until">Repeat until<input name="recurrenceUntil" type="date" /></label>
                <label class="form-field edit-scope" hidden>Edit scope<select name="editScope"><option value="occurrence">This occurrence</option><option value="series">Entire series</option></select></label>
                <div class="dialog-actions"><button id="delete-task" class="danger-button" type="button" hidden>Delete</button><span class="action-spacer"></span><button id="cancel-dialog" class="secondary-button" type="button">Cancel</button><button class="primary-button" id="save-task" type="submit">Save task</button></div>
            </form>
        </dialog>`;
    if (document.body) document.body.replaceChildren(root);
    else document.addEventListener('DOMContentLoaded', () => document.body.replaceChildren(root), { once: true });

    const content = root.querySelector('#calendar-content');
    const title = root.querySelector('#period-title');
    const message = root.querySelector('#calendar-message');
    const viewSelect = root.querySelector('#view-select');
    const dialog = root.querySelector('#task-dialog');
    const form = root.querySelector('#task-form');
    let state = null;
    let selectedTask = null;
    let visibleDate = new Date();
    let view = 'Week';
    let draggedTask = null;
    let dragSourceDate = null;
    let suppressTaskClickUntil = 0;

    const dateToIso = (date) => `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
    const parseIso = (value) => {
        if (!value) return null;
        const parts = value.slice(0, 10).split('-').map(Number);
        return new Date(parts[0], parts[1] - 1, parts[2]);
    };
    const addDays = (date, amount) => { const result = new Date(date); result.setDate(result.getDate() + amount); return result; };
    const startOfWeek = (date) => {
        const result = new Date(date.getFullYear(), date.getMonth(), date.getDate());
        const weekStartsSunday = state?.calendar?.weekStartsOn === 'Sunday';
        const offset = weekStartsSunday ? result.getDay() : (result.getDay() + 6) % 7;
        result.setDate(result.getDate() - offset);
        return result;
    };
    const weekNumber = (date) => {
        const value = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
        value.setUTCDate(value.getUTCDate() + 4 - (value.getUTCDay() || 7));
        const yearStart = new Date(Date.UTC(value.getUTCFullYear(), 0, 1));
        return Math.ceil((((value - yearStart) / 86400000) + 1) / 7);
    };
    const invoke = (payload) => {
        if (!window.Microsoft || !Microsoft.Dynamics || !Microsoft.Dynamics.NAV) return;
        Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('CalendarAction', [JSON.stringify(payload)], false,
            () => setMessage(''),
            () => setMessage('Business Central could not process that action. Refresh the calendar and try again.', true));
    };
    const setMessage = (text, isError) => {
        message.textContent = text || '';
        message.classList.toggle('is-error', Boolean(isError));
    };
    const dateRange = () => {
        if (view === 'Month') {
            const first = new Date(visibleDate.getFullYear(), visibleDate.getMonth(), 1);
            const last = new Date(visibleDate.getFullYear(), visibleDate.getMonth() + 1, 0);
            return { start: startOfWeek(first), end: addDays(startOfWeek(last), 6) };
        }
        if (view === 'Day') return { start: new Date(visibleDate), end: new Date(visibleDate) };
        const start = startOfWeek(visibleDate);
        return { start, end: addDays(start, 6) };
    };
    const notifyNavigation = () => {
        const range = dateRange();
        invoke({ action: 'navigate', view, startDate: dateToIso(range.start), endDate: dateToIso(range.end) });
    };
    const taskOccursOn = (task, date) => {
        const start = parseIso(task.baseStartDate || task.startDate);
        const until = parseIso(task.recurrenceUntil);
        if (!start || date < start || (until && date > until)) return false;
        const interval = Math.max(1, Number(task.recurrenceInterval) || 1);
        const type = task.recurrenceType || 'None';
        if (type === 'None') return dateToIso(date) === dateToIso(start);
        const days = Math.round((date - start) / 86400000);
        if (type === 'Daily') return days % interval === 0;
        if (type === 'Weekly') return date.getDay() === start.getDay() && Math.floor(days / 7) % interval === 0;
        if (type === 'Monthly') return date.getDate() === start.getDate() && ((date.getFullYear() - start.getFullYear()) * 12 + date.getMonth() - start.getMonth()) % interval === 0;
        return false;
    };
    const tasksForDate = (date) => (state?.tasks || []).filter((task) => {
        const start = parseIso(task.startDate);
        const end = parseIso(task.endDate);
        return start && end && date >= start && date <= end;
    });
    const availabilityForDate = (date) => (state?.availability || []).filter((slot) => slot.date === dateToIso(date));
    const fmtDate = (date, opts) => new Intl.DateTimeFormat(undefined, opts).format(date);
    const addDropTarget = (target, onDrop) => {
        target.addEventListener('dragover', (event) => {
            if (!draggedTask) return;
            event.preventDefault();
            if (event.dataTransfer) event.dataTransfer.dropEffect = 'move';
            target.classList.add('drop-target');
        });
        target.addEventListener('dragleave', (event) => {
            if (!(event.relatedTarget instanceof Node) || !target.contains(event.relatedTarget)) {
                target.classList.remove('drop-target');
            }
        });
        target.addEventListener('drop', (event) => {
            if (!draggedTask) return;
            event.preventDefault();
            target.classList.remove('drop-target');
            onDrop(event, draggedTask, dragSourceDate);
        });
    };
    const moveTask = (task, sourceDateText, targetDateText, targetMinutes, asAllDay) => {
        const sourceDate = parseIso(sourceDateText || task.startDate);
        const targetDate = parseIso(targetDateText);
        const originalStartDate = parseIso(task.startDate);
        const originalEndDate = parseIso(task.endDate);
        if (!sourceDate || !targetDate || !originalStartDate || !originalEndDate) return;

        const dayOffset = Math.round((targetDate - sourceDate) / 86400000);
        const startDate = addDays(originalStartDate, dayOffset);
        let endDate = addDays(originalEndDate, dayOffset);
        let startTime = String(task.startTime || '00:00').slice(0, 5);
        let endTime = String(task.endTime || '00:00').slice(0, 5);
        let allDay = Boolean(task.allDay);

        if (targetMinutes !== null) {
            const durationMinutes = allDay
                ? 60
                : Math.max(1, Math.round((originalEndDate - originalStartDate) / 86400000) * 1440 + parseTime(endTime) - parseTime(startTime));
            const endMinutes = targetMinutes + durationMinutes;
            startTime = minutesToTime(targetMinutes);
            endDate = addDays(startDate, Math.floor(endMinutes / 1440));
            endTime = minutesToTime(endMinutes % 1440);
            allDay = false;
        } else if (asAllDay) {
            allDay = true;
            startTime = '00:00';
            endTime = '00:00';
        }

        if (dateToIso(startDate) === task.startDate &&
            dateToIso(endDate) === task.endDate &&
            startTime === String(task.startTime || '').slice(0, 5) &&
            endTime === String(task.endTime || '').slice(0, 5) &&
            allDay === Boolean(task.allDay)) return;

        const payload = {
            action: task.recurrenceType && task.recurrenceType !== 'None' ? 'updateOccurrence' : 'updateTask',
            entryNo: task.entryNo,
            description: task.description || '',
            startDate: dateToIso(startDate),
            startTime: `${startTime}:00`,
            endDate: dateToIso(endDate),
            endTime: `${endTime}:00`,
            allDay,
            priority: task.priority || 'Normal',
            allowOverlap: Boolean(task.allowOverlap),
            recurrenceType: task.recurrenceType || 'None',
            recurrenceInterval: Number(task.recurrenceInterval) || 1,
            recurrenceUntil: task.recurrenceUntil || '',
            timeZoneId: state?.calendar?.timeZoneId || ''
        };
        if (payload.action === 'updateOccurrence') payload.occurrenceDate = task.occurrenceDate;
        invoke(payload);
    };
    const eventButton = (task, compact, renderedDate) => {
        const button = document.createElement('button');
        button.type = 'button';
        button.draggable = true;
        button.className = `task-chip priority-${String(task.priority || 'Normal').toLowerCase()}${compact ? ' compact' : ''}`;
        button.textContent = task.description || '(Untitled task)';
        button.title = `${task.description || 'Task'} — ${task.priority || 'Normal'}${task.allowOverlap ? ' — overlap allowed' : ''}`;
        button.setAttribute('aria-label', button.title);
        button.addEventListener('dragstart', (event) => {
            draggedTask = task;
            dragSourceDate = renderedDate || task.startDate;
            event.dataTransfer.effectAllowed = 'move';
            event.dataTransfer.setData('text/plain', String(task.id || task.entryNo));
            root.classList.add('is-dragging');
            button.classList.add('is-dragging');
        });
        button.addEventListener('dragend', () => {
            root.classList.remove('is-dragging');
            content.querySelectorAll('.drop-target').forEach((target) => target.classList.remove('drop-target'));
            button.classList.remove('is-dragging');
            draggedTask = null;
            dragSourceDate = null;
            suppressTaskClickUntil = Date.now() + 250;
        });
        button.addEventListener('click', () => {
            if (Date.now() < suppressTaskClickUntil) return;
            openTask(task);
        });
        return button;
    };
    const renderMonth = () => {
        const range = dateRange();
        const monthStart = new Date(visibleDate.getFullYear(), visibleDate.getMonth(), 1);
        title.textContent = fmtDate(visibleDate, { month: 'long', year: 'numeric' });
        const grid = document.createElement('div');
        grid.className = 'month-grid';
        const labels = [];
        for (let i = 0; i < 7; i++) labels.push(fmtDate(addDays(range.start, i), { weekday: 'short' }));
        labels.forEach((label) => { const el = document.createElement('div'); el.className = 'weekday-label'; el.textContent = label; grid.append(el); });
        for (let day = new Date(range.start); day <= range.end; day = addDays(day, 1)) {
            const cell = document.createElement('section');
            cell.className = `month-day${day.getMonth() !== monthStart.getMonth() ? ' outside-month' : ''}${dateToIso(day) === dateToIso(new Date()) ? ' is-today' : ''}`;
            cell.dataset.date = dateToIso(day);
            addDropTarget(cell, (_event, task, sourceDate) => moveTask(task, sourceDate, cell.dataset.date, null, false));
            const head = document.createElement('div'); head.className = 'month-day-head';
            const dayNumber = document.createElement('span'); dayNumber.className = 'day-number'; dayNumber.textContent = String(day.getDate());
            head.append(dayNumber);
            if (state?.calendar?.showWeekNumbers && day.getDay() === 1) { const week = document.createElement('span'); week.className = 'week-number'; week.textContent = `W${weekNumber(day)}`; head.append(week); }
            cell.append(head);
            availabilityForDate(day).forEach((slot) => { const badge = document.createElement('span'); badge.className = `availability-badge${slot.available ? '' : ' unavailable'}`; badge.textContent = slot.allDay ? (slot.available ? 'Available' : 'Unavailable') : `${slot.startTime.slice(0, 5)}–${slot.endTime.slice(0, 5)}`; cell.append(badge); });
            tasksForDate(day).forEach((task) => cell.append(eventButton(task, true, dateToIso(day))));
            cell.addEventListener('dblclick', () => openTask(null, day));
            grid.append(cell);
        }
        content.replaceChildren(grid);
    };
    const timeLabel = (minutes) => `${String(Math.floor(minutes / 60)).padStart(2, '0')}:00`;
    const renderTimeView = () => {
        const range = dateRange();
        const dayCount = view === 'Day' ? 1 : 7;
        title.textContent = view === 'Day' ? fmtDate(visibleDate, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }) : `${fmtDate(range.start, { month: 'short', day: 'numeric' })} – ${fmtDate(range.end, { month: 'short', day: 'numeric', year: 'numeric' })}`;
        const board = document.createElement('div'); board.className = 'time-board';
        const top = document.createElement('div'); top.className = 'time-board-head';
        const spacer = document.createElement('div'); spacer.className = 'time-label-spacer'; top.append(spacer);
        const dayDates = [];
        for (let index = 0; index < dayCount; index++) {
            const date = addDays(range.start, index); dayDates.push(date);
            const heading = document.createElement('div'); heading.className = `time-day-heading${dateToIso(date) === dateToIso(new Date()) ? ' is-today' : ''}`;
            heading.innerHTML = `<span>${fmtDate(date, { weekday: 'short' })}</span><strong>${date.getDate()}</strong>`;
            top.append(heading);
        }
        board.append(top);
        const allDayRow = document.createElement('div'); allDayRow.className = 'all-day-row';
        const allDayLabel = document.createElement('div'); allDayLabel.className = 'time-label'; allDayLabel.textContent = 'All day'; allDayRow.append(allDayLabel);
        dayDates.forEach((date) => {
            const slot = document.createElement('div'); slot.className = 'all-day-slot';
            slot.dataset.date = dateToIso(date);
            addDropTarget(slot, (_event, task, sourceDate) => moveTask(task, sourceDate, slot.dataset.date, null, true));
            tasksForDate(date).filter((task) => task.allDay).forEach((task) => slot.append(eventButton(task, true, dateToIso(date))));
            allDayRow.append(slot);
        });
        board.append(allDayRow);
        const timeline = document.createElement('div'); timeline.className = 'timeline';
        const labelsColumn = document.createElement('div'); labelsColumn.className = 'time-labels';
        for (let hour = 0; hour < 24; hour++) { const label = document.createElement('div'); label.className = 'time-label'; label.textContent = timeLabel(hour * 60); labelsColumn.append(label); }
        timeline.append(labelsColumn);
        const columns = document.createElement('div'); columns.className = 'day-columns'; columns.style.setProperty('--day-count', String(dayCount));
        dayDates.forEach((date, index) => {
            const column = document.createElement('div'); column.className = 'day-column'; column.dataset.date = dateToIso(date); column.dataset.index = String(index);
            addDropTarget(column, (event, task, sourceDate) => {
                const bounds = column.getBoundingClientRect();
                const minutes = Math.min(1410, Math.max(0, Math.floor(((event.clientY - bounds.top) / bounds.height) * 1440 / 30) * 30));
                moveTask(task, sourceDate, column.dataset.date, minutes, false);
            });
            for (let hour = 0; hour < 24; hour++) { const line = document.createElement('div'); line.className = 'hour-line'; line.style.top = `${hour / 24 * 100}%`; column.append(line); }
            availabilityForDate(date).filter((slot) => !slot.allDay).forEach((slot) => {
                const startMins = parseTime(slot.startTime); const endMins = parseTime(slot.endTime);
                const zone = document.createElement('div'); zone.className = `availability-zone${slot.available ? '' : ' unavailable'}`;
                zone.style.top = `${startMins / 1440 * 100}%`; zone.style.height = `${Math.max(1, (endMins - startMins) / 1440 * 100)}%`;
                zone.title = slot.available ? 'Available time' : 'Unavailable time'; column.append(zone);
            });
            tasksForDate(date).filter((task) => !task.allDay).forEach((task) => {
                const event = eventButton(task, false, dateToIso(date)); event.classList.add('timed-task');
                const startMins = parseTime(task.startTime); const endMins = parseTime(task.endTime);
                event.style.top = `${startMins / 1440 * 100}%`; event.style.height = `${Math.max(1.7, (endMins - startMins) / 1440 * 100)}%`;
                column.append(event);
            });
            column.addEventListener('dblclick', (event) => { const rect = column.getBoundingClientRect(); const mins = Math.floor((event.clientY - rect.top) / rect.height * 1440 / 30) * 30; openTask(null, date, mins); });
            columns.append(column);
        });
        timeline.append(columns); board.append(timeline); content.replaceChildren(board);
    };
    const parseTime = (time) => { const match = String(time || '00:00').match(/^(\d{1,2}):(\d{2})/); return match ? Number(match[1]) * 60 + Number(match[2]) : 0; };
    const minutesToTime = (minutes) => `${String(Math.floor(minutes / 60) % 24).padStart(2, '0')}:${String(minutes % 60).padStart(2, '0')}`;
    const render = () => {
        if (!state) return;
        view = state.view || view;
        viewSelect.value = view;
        root.dataset.theme = String(state.calendar?.theme || 'BusinessCentral').toLowerCase();
        if (view === 'Month') renderMonth(); else renderTimeView();
    };
    const openTask = (task, date, minute) => {
        selectedTask = task ? { ...task } : null;
        form.reset();
        const chosenDate = date || (task && parseIso(task.startDate)) || visibleDate;
        form.elements.startDate.value = dateToIso(chosenDate);
        form.elements.endDate.value = task?.endDate || dateToIso(chosenDate);
        form.elements.startTime.value = task?.startTime?.slice(0, 5) || (minute !== undefined ? timeLabel(Math.floor(minute / 60)) : '09:00');
        form.elements.endTime.value = task?.endTime?.slice(0, 5) || (minute !== undefined ? timeLabel(Math.floor(minute / 60) + 1) : '10:00');
        form.elements.description.value = task?.description || '';
        form.elements.allDay.checked = Boolean(task?.allDay);
        form.elements.priority.value = task?.priority || 'Normal';
        form.elements.allowOverlap.checked = Boolean(task?.allowOverlap);
        form.elements.recurrenceType.value = task?.recurrenceType || 'None';
        form.elements.recurrenceInterval.value = task?.recurrenceInterval || 1;
        form.elements.recurrenceUntil.value = task?.recurrenceUntil || '';
        root.querySelector('#dialog-title').textContent = task ? 'Edit task' : 'New task';
        root.querySelector('#delete-task').hidden = !task;
        root.querySelector('.edit-scope').hidden = !task || task.recurrenceType === 'None';
        dialog.showModal();
        form.elements.description.focus();
    };
    const readForm = () => ({
        description: form.elements.description.value.trim(),
        startDate: form.elements.startDate.value,
        startTime: form.elements.allDay.checked ? '00:00:00' : `${form.elements.startTime.value}:00`,
        endDate: form.elements.endDate.value,
        endTime: form.elements.allDay.checked ? '00:00:00' : `${form.elements.endTime.value}:00`,
        allDay: form.elements.allDay.checked,
        priority: form.elements.priority.value,
        allowOverlap: form.elements.allowOverlap.checked,
        recurrenceType: form.elements.recurrenceType.value,
        recurrenceInterval: Number(form.elements.recurrenceInterval.value) || 1,
        recurrenceUntil: form.elements.recurrenceUntil.value,
        timeZoneId: state?.calendar?.timeZoneId || ''
    });
    const changePeriod = (direction) => {
        if (view === 'Month') visibleDate = new Date(visibleDate.getFullYear(), visibleDate.getMonth() + direction, 1);
        else if (view === 'Week') visibleDate = addDays(visibleDate, direction * 7);
        else visibleDate = addDays(visibleDate, direction);
        notifyNavigation();
    };

    root.querySelector('#previous-period').addEventListener('click', () => changePeriod(-1));
    root.querySelector('#next-period').addEventListener('click', () => changePeriod(1));
    root.querySelector('#today').addEventListener('click', () => { visibleDate = new Date(); notifyNavigation(); });
    root.querySelector('#add-task').addEventListener('click', () => openTask(null));
    viewSelect.addEventListener('change', () => { view = viewSelect.value; notifyNavigation(); });
    root.querySelector('#close-dialog').addEventListener('click', () => dialog.close());
    root.querySelector('#cancel-dialog').addEventListener('click', () => dialog.close());
    form.elements.allDay.addEventListener('change', () => root.querySelector('.time-fields').hidden = form.elements.allDay.checked);
    form.elements.recurrenceType.addEventListener('change', () => root.querySelector('.recurrence-until').hidden = form.elements.recurrenceType.value === 'None');
    form.addEventListener('submit', (event) => {
        event.preventDefault();
        const values = readForm();
        if (!values.description || !values.startDate || !values.endDate) return;
        if (selectedTask) {
            values.entryNo = selectedTask.entryNo;
            values.occurrenceDate = selectedTask.occurrenceDate;
            const isRecurringTask = selectedTask.recurrenceType !== 'None';
            if (isRecurringTask && form.elements.editScope.value === 'occurrence') {
                invoke({ action: 'updateOccurrence', ...values });
            } else {
                if (values.startDate === selectedTask.startDate) values.startDate = selectedTask.seriesStartDate;
                if (values.endDate === selectedTask.endDate) values.endDate = selectedTask.seriesEndDate;
                invoke({ action: 'updateTask', ...values });
            }
        } else invoke({ action: 'createTask', ...values });
        dialog.close();
    });
    root.querySelector('#delete-task').addEventListener('click', () => {
        if (!selectedTask) return;
        const isRecurringTask = selectedTask.recurrenceType !== 'None';
        const wholeSeries = isRecurringTask && form.elements.editScope.value === 'series';
        const confirmation = !isRecurringTask ? 'Delete this task?' : wholeSeries ? 'Delete the entire repeating series?' : 'Delete this task occurrence?';
        if (!window.confirm(confirmation)) return;
        if (!isRecurringTask || wholeSeries) invoke({ action: 'deleteTask', entryNo: selectedTask.entryNo });
        else invoke({ action: 'cancelOccurrence', entryNo: selectedTask.entryNo, occurrenceDate: selectedTask.occurrenceDate });
        dialog.close();
    });

    window.SetSnapshot = function (snapshotText) {
        try {
            state = typeof snapshotText === 'string' ? JSON.parse(snapshotText) : snapshotText;
            view = state.view || view;
            const snapshotStart = parseIso(state.fromDate);
            visibleDate = (view === 'Month' && snapshotStart ? addDays(snapshotStart, 7) : snapshotStart) || visibleDate;
            setMessage('');
            render();
        } catch (error) {
            setMessage('The calendar data from Business Central could not be displayed.', true);
        }
    };

    window.addEventListener('load', function () {
        document.body.classList.add('calendar-host');
        Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('ControlAddInReady', [], false);
    });
}());
