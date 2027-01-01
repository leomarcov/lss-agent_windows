#Requires -RunAsAdministrator

#===================================================================================
# LABADMIN SCRIPT SERVER AGENT INSTALL FOR WINDOWS
#         FILE: install.ps1
#  DESCRIPTION: Labadmin script server client agent install for Windows hosts
#
#       AUTHOR: Leonardo Marco (labadmin@leonardomarco.com)
#	   LICENSE: GNU General Public License v3.0
#      VERSION: 2027.01.01
#      CREATED: 2022.06.28
#=================================================================================== 


#===============================================================================
#  GLOBAL CONFIG VARIABLES
#===============================================================================
$current_dir=$PSScriptRoot
$install_dir="${ENV:ProgramFiles}\labadmin\lss-agent"
$conf_dir="${install_dir}/conf"
$agent_user="labadmin"


#===============================================================================
#  CHECK CREDENTIALS
#===============================================================================
# Run as admin (#Requires not found when load install from URL)
if(!((New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))) {
	Write-Error "Must exec as Administrator"
	exit 1
}

#===============================================================================
#  CREATE LOCAL USER FOR SCRIPT EXECUTION
#===============================================================================
Write-Host "`nCreating local user $agent_user" -ForegroundColor Green
# labadmin user not exists
if (-not (Get-LocalUser -Name $agent_user -ErrorAction SilentlyContinue)) {
	# Generate random password
	$bytes = New-Object byte[] 48
	[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
	$password = ConvertTo-SecureString ([Convert]::ToBase64String($bytes)) -AsPlainText -Force

	# Create user
	New-LocalUser -Name $agent_user -FullName "Labadmin Script Server Agent" -Password $password
    Set-LocalUser -Name $agent_user -PasswordNeverExpires:$true
	Add-LocalGroupMember -Member $agent_user -SID "S-1-5-32-544"			# Add user to local Administrators group
	# Hide user from login screen:
	New-Item 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\SpecialAccounts\UserList' -Force | New-ItemProperty -Name $agent_user -Value 0 -PropertyType DWord -Force
# labadmin user exists
} else {
	if ((Get-LocalGroupMember -SID "S-1-5-32-544").SID.Value -notcontains (Get-LocalUser -Name $agent_user).SID.Value) {
	    Write-Error "User $agent_user exists but is not a member of the Administrators group"
		exit 1
	}
	Write-Host "User $agent_user exists and is a member of the Administrators group"
}


#===============================================================================
#  COPY REPOSITORY
#===============================================================================
Write-Host "`nCreating directory: $install_dir ..." -ForegroundColor Green
if ($current_dir -ne $install_dir) {
    if (Test-Path -LiteralPath $install_dir) {
        Remove-Item -LiteralPath $install_dir -Recurse -Force -ErrorAction Stop
    }
    Copy-Item -LiteralPath $current_dir -Destination $install_dir -Recurse -Force -ErrorAction Stop
} else {
    Write-Host "Labadmin installation directory matches install dir (using it)"
}

$err=$false
if(!(Test-Path -LiteralPath "${conf_dir}\lss-agent.conf.ps1")) {
	Write-Host "`nERROR: Agent config file not found" -ForegroundColor Red
	Write-Host "  * Creating custom config file: ${conf_dir}\conf\lss-agent.conf.ps1"
	Write-Host "  * Edit config file: ${conf_dir}\conf\lss-agent.conf.ps1 and exec install again"
	Copy-Item -LiteralPath "${install_dir}\templates\lss-agent.conf.ps1" -Destination $conf_dir -Recurse -Force -ErrorAction Stop
	$err=$true
} else {
	Write-Host "`nAgent config file found" -ForegroundColor Green
}

if(!(Test-Path -LiteralPath "${conf_dir}\id_lss-agent.pk")) {
	Write-Host "`nERROR: LSS SSH private key NOT found" -ForegroundColor Red
	Write-Host "Copy LSS server SSH private key to: ${conf_dir}\id_lss-agent.pk and exec install again"
	$err=$true
} else {
	Write-Host "`nLSS SSH private key found" -ForegroundColor Green
}

if($err) { exit 1 }

# Set key permissions
$pk_file="${install_dir}\conf\id_lss-agent.pk"
$acl=Get-Acl $pk_file
$acl.SetAccessRuleProtection($true, $false)
$acl.Access | ForEach-Object { $acl.RemoveAccessRule($_) }
$adminsgrp_name=(New-Object System.Security.Principal.SecurityIdentifier 'S-1-5-32-544').Translate([type]'System.Security.Principal.NTAccount').value
$acl.SetOwner((New-Object System.Security.Principal.Ntaccount($adminsgrp_name)))
$acl.SetAccessRule((New-Object System.Security.AccessControl.FileSystemAccessRule($adminsgrp_name,"FullControl", "Allow")))
Set-Acl -Path $pk_file -AclObject $acl


#===============================================================================
#  INSTALL POSH-SSH
#===============================================================================
if(!(Get-Module Posh-SSH)) { 
	Write-Host "`nInstalling Posh-SSH module..." -ForegroundColor Green
	[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12		# ENABLE TLS 1.2
	#Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Force -Verbose
	Install-Module -Name Posh-SSH -Force
	# Test connection: New-SSHSession -ComputerName 10.0.2.15 -Port 58889 -AcceptKey -Credential alumno 
	# Test connection: New-SSHSession -ComputerName 10.0.2.15 -Port 58889 -AcceptKey -Credential alumno -KeyFile 'c:\windows\...'
}

#===============================================================================
#  CREATE SCHEDULE JOB
#===============================================================================
Write-Host "`nRegistering scheduled job..." -ForegroundColor Green
Start-Process powershell -Wait -Credential $agent_user_cred -ArgumentList "-File `"${agent_path}\lss-config-schedule.ps1`" -register"
