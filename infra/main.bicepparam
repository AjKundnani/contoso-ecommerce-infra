using './main.bicep'

param environment = 'production'
param adminPassword = readEnvironmentVariable('ADMIN_PASSWORD', '')
