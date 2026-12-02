/// Dates the way the design writes them (en-GB): "7 Mar 2027", "22 June 2027", "Monday 22 June 2027".
const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1].substring(0, 3)} ${d.year}';

String longDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String weekdayDate(DateTime d) => '${_days[d.weekday - 1]} ${longDate(d)}';
