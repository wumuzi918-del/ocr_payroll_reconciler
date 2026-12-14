module ocr_payroll_reconciler

import math

pub struct PayrollRow {
pub:
	employee_id      string
	regular_hours    f64
	overtime_hours   f64
	hourly_rate      f64
	overtime_factor  f64 = 1.5
	gross_pay        f64
	tax_withheld     f64
	other_deductions f64
	net_pay          f64
}

pub struct AuditVerdict {
pub:
	employee_id     string
	gross_valid     bool
	net_valid       bool
	gross_delta     f64
	net_delta       f64
}

// parse_amount normalizes OCR currency strings including $, commas, and parenthesized negatives.
pub fn parse_amount(raw string) !f64 {
	mut s := raw.trim_space()
	if s.len == 0 || s == '-' {
		return 0.0
	}
	mut negative := false
	if s.starts_with('(') && s.ends_with(')') {
		negative = true
		s = s[1..s.len - 1]
	} else if s.starts_with('-') {
		negative = true
		s = s[1..]
	}
	s = s.replace('$', '').replace(',', '').replace(' ', '')
	val := s.f64()
	return if negative { -val } else { val }
}

// verify_row validates Gross = Regular*Rate + Overtime*Rate*Factor and Net = Gross - Taxes - Deductions.
pub fn verify_row(row PayrollRow, tolerance f64) AuditVerdict {
	expected_gross := (row.regular_hours * row.hourly_rate) + (row.overtime_hours * row.hourly_rate * row.overtime_factor)
	gross_delta := math.abs(row.gross_pay - expected_gross)

	expected_net := row.gross_pay - row.tax_withheld - row.other_deductions
	net_delta := math.abs(row.net_pay - expected_net)

	return AuditVerdict{
		employee_id: row.employee_id
		gross_valid: gross_delta <= tolerance
		net_valid: net_delta <= tolerance
		gross_delta: gross_delta
		net_delta: net_delta
	}
}

// verify_batch_net checks whether the sum of individual net_pay values matches the printed payroll register total.
pub fn verify_batch_net(rows []PayrollRow, printed_total f64, tolerance f64) bool {
	mut total := 0.0
	for r in rows {
		total += r.net_pay
	}
	return math.abs(total - printed_total) <= tolerance
}
