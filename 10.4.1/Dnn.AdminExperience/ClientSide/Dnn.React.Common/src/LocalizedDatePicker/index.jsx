// START persian-dnnsoftware
import React from "react";
import GregorianDatePicker from "../DatePicker";
import PersianDatePicker from "../PersianDatePicker";
import { isPersianCulture, parseJalaliDateTime } from "../PersianDatePicker/calendarUtils";

const normalizePersianDate = value => {
    if (!value) {
        return value;
    }
    const jalaliDate = parseJalaliDateTime(value);
    const date = jalaliDate || new Date(value);
    return Number.isNaN(date.getTime()) ? null : date;
};

const LocalizedDatePicker = props => {
    if (!isPersianCulture()) {
        return <GregorianDatePicker {...props} />;
    }
    const normalizedProps = {
        ...props,
        date: normalizePersianDate(props.date),
        secondDate: normalizePersianDate(props.secondDate),
        minDate: normalizePersianDate(props.minDate),
        maxDate: normalizePersianDate(props.maxDate),
        minSecondDate: normalizePersianDate(props.minSecondDate),
        maxSecondDate: normalizePersianDate(props.maxSecondDate)
    };
    return <PersianDatePicker {...normalizedProps} />;
};

export default LocalizedDatePicker;
// END persian-dnnsoftware
