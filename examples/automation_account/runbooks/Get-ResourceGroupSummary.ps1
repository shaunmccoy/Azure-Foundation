param(
    [string] $NamePrefix = ""
)

# Signs in as the Automation account's managed identity; there is no credential to store.
Connect-AzAccount -Identity | Out-Null

Get-AzResourceGroup |
    Where-Object { $_.ResourceGroupName -like "$NamePrefix*" } |
    ForEach-Object { Write-Output "$($_.ResourceGroupName) ($($_.Location))" }
