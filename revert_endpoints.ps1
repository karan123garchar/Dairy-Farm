$file = 'lib\services\auth_service.dart'
$content = Get-Content $file -Raw -Encoding UTF8

# Revert base URLs back to /api (backend is not on v1)
$content = $content.Replace("'http://127.0.0.1:8000/api/v1'", "'http://127.0.0.1:8000/api'")
$content = $content.Replace("'http://127.0.0.1:8000/api/v1/main-admin'", "'http://127.0.0.1:8000/api/main-admin'")

# Revert auth routes back to flat (no /auth/ prefix)
$content = $content.Replace('$_baseUrl/auth/register', '$_baseUrl/register')
$content = $content.Replace('$_baseUrl/auth/login', '$_baseUrl/login')
$content = $content.Replace('$_baseUrl/auth/profile', '$_baseUrl/profile')

# Revert employees back to laborers
$content = $content.Replace('$_baseUrl/employees/attendance', '$_baseUrl/labor-attendance')
$content = $content.Replace('$_baseUrl/employees/salaries', '$_baseUrl/labor-salaries')
$content = $content.Replace('$_baseUrl/employees', '$_baseUrl/laborers')

# Revert labor-expense report
$content = $content.Replace('$_baseUrl/reports/labor-expense', '$_baseUrl/reports/labor/expense')

Set-Content $file $content -Encoding UTF8
Write-Host 'Reverted to original working API paths.'
