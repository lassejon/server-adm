# UserManagement.ps1
# Global liste til brugere
# Bruges på script-scope så alle functions kan se den
if (-not $script:Users) {
    $script:Users = @()
}

function Add-User {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [Parameter(Mandatory, Position = 1)]
        [int]$Age
    )

    # Tjek om brugeren allerede findes
    $existing = $script:Users | Where-Object Name -eq $Name
    if ($existing) {
        Write-Warning "User '$Name' findes allerede. Brug Update-Users til at opdatere alder."
        return
    }

    $user = [PSCustomObject]@{
        Name = $Name
        Age  = $Age
    }

    $script:Users += $user

    # Returnér brugeren (så den kan bruges i en pipeline)
    $user
}

function Get-Users {
    [CmdletBinding()]
    param(
        [Parameter(ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, Position = 0)]
        [string]$Name
    )

    process {
        if ([string]::IsNullOrWhiteSpace($Name)) {
            # Ingen navn -> returnér hele listen
            $script:Users
        }
        else {
            # Returnér brugere med det navn
            $script:Users | Where-Object Name -eq $Name
        }
    }
}

function Update-Users {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Name,

        [Parameter(Mandatory, Position = 1)]
        [int]$Age
    )

    $user = $script:Users | Where-Object Name -eq $Name
    if (-not $user) {
        Write-Warning "User '$Name' blev ikke fundet."
        return
    }

    foreach ($u in $user) {
        $u.Age = $Age
    }

    # Returnér den/de opdaterede brugere
    $user
}

function Remove-User {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, Position = 0)]
        [string]$Name
    )

    process {
        $toRemove = $script:Users | Where-Object Name -eq $Name
        if (-not $toRemove) {
            Write-Warning "User '$Name' blev ikke fundet."
            return
        }

        foreach ($u in $toRemove) {
            if ($PSCmdlet.ShouldProcess($u.Name, "Remove user")) {
                $script:Users = $script:Users | Where-Object Name -ne $u.Name
                $u   # returnér den slettede bruger
            }
        }
    }
}
