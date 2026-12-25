function daysInMonth(day) {
    return new Date(day.getFullYear(), day.getMonth() + 1, 0).getDate();
}

export function occursOn(event, day) {
    const [year, month, date] = event.day.split("-").map(Number);
    const first = new Date(year, month - 1, date);

    if (day < first) return false;

    // Le 31 et le 29 février passent au dernier jour des mois plus courts.
    const isSameDate = day.getDate() === Math.min(date, daysInMonth(day));

    switch (event.repeat) {
        case "week":
            return day.getDay() === first.getDay();
        case "month":
            return isSameDate;
        case "year":
            return isSameDate && day.getMonth() === first.getMonth();
        default:
            return day.getTime() === first.getTime();
    }
}
