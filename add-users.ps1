# Connect to Microsoft Teams
Connect-MicrosoftTeams

# Load users from the CSV file
$users = Import-Csv -Path "./add-users.csv"

# Enable or disable private channel creation
$createChannelsIfNotExist = $true

# Teams group ID
# Specify the team name or ID
$teamName = "[Tests] Scripts" # Replace with your team name
$teamId = $null  # Leave empty to retrieve by name, or set the ID manually. Once you have it, specify it to save time for future runs.

if (-not $teamId) {
    Write-Host "Searching for Teams group with name: $teamName"
    $team = Get-Team | Where-Object { $_.DisplayName -eq $teamName }
    if ($team) {
        $teamId = $team.GroupId
        Write-Host "Team ID found: $teamId"
    } else {
        throw "Team '$teamName' not found."
    }
}

foreach ($user in $users) {
    try {
        # Add user to the main team
        Add-TeamUser -GroupId $teamId -User $user.mail
        Write-Host "User added to team: $($user.mail)"

        # Get team channels
        $channels = Get-TeamChannel -GroupId $teamId

        # Split channel list (remove quotes, split by comma)
        $channelList = $user.channels -replace "'", "" -split ","
        foreach ($channelName in $channelList) {
            $channelName = $channelName.Trim()
            if ($channelName -eq "") { continue }
            $channel = $channels | Where-Object { $_.DisplayName -eq $channelName }
            if (-not $channel) {
                if ($createChannelsIfNotExist) {
                    Write-Host "Channel '$channelName' not found, creating..."
                    try {
                        $channel = New-TeamChannel -GroupId $teamId -DisplayName $channelName -MembershipType Private
                        Write-Host "Channel created: $channelName"
                    } catch {
                        Write-Host "Error creating channel for: $($user.mail) - $_"
                        continue
                    }
                } else {
                    Write-Host "Channel '$channelName' not found and creation is disabled."
                    continue
                }
            }
            # Add user to the private channel
            Add-TeamChannelUser -GroupId $teamId -DisplayName $channelName -User $user.mail
            Write-Host "User added to channel: $channelName"
        }
    } catch {
        Write-Host "Error with user: $($user.mail) - $_"
    }
}
