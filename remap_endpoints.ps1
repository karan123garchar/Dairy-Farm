$file = 'lib\services\auth_service.dart'
$content = Get-Content $file -Raw -Encoding UTF8

# Remap laborers -> employees
$content = $content.Replace('$_baseUrl/laborers', '$_baseUrl/employees')
# Remap labor-attendance -> employees/attendance
$content = $content.Replace('$_baseUrl/labor-attendance', '$_baseUrl/employees/attendance')
# Remap labor-salaries -> employees/salaries
$content = $content.Replace('$_baseUrl/labor-salaries', '$_baseUrl/employees/salaries')
# Remap reports/labor/expense -> reports/labor-expense
$content = $content.Replace('$_baseUrl/reports/labor/expense', '$_baseUrl/reports/labor-expense')

Set-Content $file $content -Encoding UTF8
Write-Host 'Endpoint remap done.'
