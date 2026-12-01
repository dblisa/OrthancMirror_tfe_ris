
// =========================================
// 1. GET HTML ELEMENTS
// =========================================

const calendarGrid = document.getElementById('calendar-grid');
const monthLabel = document.getElementById('month-label');
const selectedDateLabel = document.getElementById('selected-date');


// =========================================
// 2. INITIALIZE DATES
// =========================================

let selectedDate = new Date();

let displayedMonth = new Date(
    selectedDate.getFullYear(),
    selectedDate.getMonth(),
    1
);


// =========================================
// 3. DATE FORMATS
// =========================================

const monthFormat = new Intl.DateTimeFormat('en-GB', {
    month: 'long',
    year: 'numeric'
});

const dateFormat = new Intl.DateTimeFormat('en-GB', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    year: 'numeric'
});


// =========================================
// 4. COMPARE TWO DATES
// =========================================

function sameDay(a, b) {

    return a.getFullYear() === b.getFullYear()
        && a.getMonth() === b.getMonth()
        && a.getDate() === b.getDate();

}


// =========================================
// 5. GENERATE THE CALENDAR
// =========================================

function renderCalendar() {

    const year = displayedMonth.getFullYear();
    const month = displayedMonth.getMonth();

    const today = new Date();

    // Monday is the first day of the week.

    const firstDay =
        (new Date(year, month, 1).getDay() + 6) % 7;

    // Number of days in the current month.

    const daysInMonth =
        new Date(year, month + 1, 0).getDate();

    // Number of cells required in the calendar.

    const totalCells =
        Math.ceil((firstDay + daysInMonth) / 7) * 7;


    // Update labels.

    monthLabel.textContent =
        monthFormat.format(displayedMonth);

    selectedDateLabel.textContent =
        dateFormat.format(selectedDate);


    // Clear previous calendar.

    calendarGrid.replaceChildren();


    // Generate all cells.

    for (let i = 0; i < totalCells; i++) {

        const day = i - firstDay + 1;


        // Empty cells outside the current month.

        if (day < 1 || day > daysInMonth) {

            const empty = document.createElement('div');

            empty.className = 'day-cell empty';

            empty.setAttribute('aria-hidden', 'true');

            calendarGrid.appendChild(empty);

            continue;

        }


        // Create a day cell.

        const date = new Date(year, month, day);

        const cell = document.createElement('button');

        cell.type = 'button';

        cell.className = 'day-cell';

        cell.setAttribute(
            'aria-label',
            dateFormat.format(date)
        );

        cell.setAttribute(
            'aria-pressed',
            String(sameDay(date, selectedDate))
        );


        // Highlight today's date.

        if (sameDay(date, today)) {

            cell.classList.add('today');

            cell.setAttribute('aria-current', 'date');

        }


        // Highlight selected date.

        if (sameDay(date, selectedDate)) {

            cell.classList.add('selected');

        }


        // Add the day number.

        const number = document.createElement('span');

        number.className = 'day-number';

        number.textContent = day;

        cell.appendChild(number);


        // Select a day when clicked.

        cell.addEventListener('click', () => {

            selectedDate = date;

            // Remove the previous selection.

            calendarGrid
                .querySelectorAll('button.selected')
                .forEach(previous => {

                    previous.classList.remove('selected');

                    previous.setAttribute(
                        'aria-pressed',
                        'false'
                    );

                });

            // Highlight the new selection.

            cell.classList.add('selected');

            cell.setAttribute('aria-pressed', 'true');


            // Update the right panel.

            selectedDateLabel.textContent =
                dateFormat.format(selectedDate);

        });


        calendarGrid.appendChild(cell);

    }

}


// =========================================
// 6. CHANGE MONTH
// =========================================

function changeMonth(offset) {

    displayedMonth = new Date(

        displayedMonth.getFullYear(),
        displayedMonth.getMonth() + offset,
        1

    );

    renderCalendar();

}


// =========================================
// 7. PREVIOUS MONTH BUTTON
// =========================================

document.getElementById('previous-month')
    .addEventListener('click', () => {

        changeMonth(-1);

    });


// =========================================
// 8. NEXT MONTH BUTTON
// =========================================

document.getElementById('next-month')
    .addEventListener('click', () => {

        changeMonth(1);

    });


// =========================================
// 9. TODAY BUTTON
// =========================================

document.getElementById('today-button')
    .addEventListener('click', () => {

        selectedDate = new Date();

        displayedMonth = new Date(

            selectedDate.getFullYear(),
            selectedDate.getMonth(),
            1

        );

        renderCalendar();

    });


// =========================================
// 10. DISPLAY CALENDAR ON PAGE LOAD
// =========================================

renderCalendar();
