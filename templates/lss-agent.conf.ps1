#===================================================================================
# LABADMIN SCRIPT SERVER AGENT CONFIG
#         FILE: lss-agent.conf.ps1
#  DESCRIPTION: Labadmin script server agent config file template 
#
#       AUTHOR: Leonardo Marco (labadmin@leonardomarco.com)
#      LICENSE: GNU General Public License v3.0
#=================================================================================== 

#===============================================================================
#  GLOBAL CONFIG VARIABLES
#===============================================================================
$repository="windows"                                             # Server repository name
$sshaddress="192.168.0.100"                                       # LSS SSH IP address
$sshport="222"                                                    # LSS SSH port
$sshuser="lss-agent"                                              # LSS SSH username
$sshprivatekey_path="${agent_path}\conf\id_lss-agent.pk"          # LSS SSH private key path for client ssh authentication
$sshfingerprint="l9MwSURgt5BPj+3pEK4Qwh4IpiABJkuEXAGTMSs7S8A"     # LSS SSH public key fingerprint for server ssh authentication
