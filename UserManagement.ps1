# UserManagement.ps1
# Øvelse 2 – Avanceret PowerShell User Management

# Global liste til brugere
if (-not $script:Users) {
    $script:Users = @()
}

#region Add-User (alias: New-User)

function Add-User {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Mandatory, Position = 1)]
        [ValidateRange(1,120)]
        [int]$Age
    )

    # Tjek om brugeren allerede findes
    if ($script:Users.Name -contains $Name) {
        Write-Error "User '$Name' findes allerede. Brug Update-User/Set-User til at opdatere alder."
        return
    }

    $user = [PSCustomObject]@{
        Name = $Name
        Age  = $Age
    }

    $script:Users += $user

    Write-Verbose "Oprettede bruger '$Name' med alder $Age"

    # Output objektet
    $user
}

# Alias så opgaven virker med eksemplet:
# New-User -Name "Peter" -Age 25
Set-Alias -Name New-User -Value Add-User -Scope Script

#endregion

#region Get-User

function Get-User {
    [CmdletBinding()]
    param(
        [Parameter(ValueFromPipeline = $true,
                   ValueFromPipelineByPropertyName = $true,
                   Position = 0)]
        [string[]]$Name
    )

    process {
        # Ingen navn angivet → returnér alle brugere
        if (-not $Name -or $Name.Count -eq 0) {
            return $script:Users
        }

        foreach ($n in $Name) {
            if ([string]::IsNullOrWhiteSpace($n)) { continue }

            # Wildcard support (P*, *er osv.)
            if ([System.Management.Automation.WildcardPattern]::ContainsWildcardCharacters($n)) {
                $script:Users | Where-Object { $_.Name -like $n }
            }
            else {
                $script:Users | Where-Object { $_.Name -eq $n }
            }
        }
    }
}

#endregion

#region Update-User (alias: Set-User)

function Update-User {
    [CmdletBinding()]
    param(
        # Pipeline: Get-User Peter | Update-User -Age 30
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ParameterSetName = 'ByObject'
        )]
        [psobject]$InputObject,

        # Direkte: Update-User -Name "Peter" -Age 30
        [Parameter(
            Mandatory = $true,
            Position = 0,
            ParameterSetName = 'ByName'
        )]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [ValidateRange(1,120)]
        [int]$Age
    )

    process {
        $targetName = switch ($PSCmdlet.ParameterSetName) {
            'ByObject' { $InputObject.Name }
            'ByName'   { $Name }
        }

        $users = $script:Users | Where-Object { $_.Name -eq $targetName }

        if (-not $users -or $users.Count -eq 0) {
            Write-Error "User '$targetName' blev ikke fundet."
            return
        }

        foreach ($u in $users) {
            $oldAge = $u.Age
            $u.Age  = $Age
            Write-Verbose "Opdaterer '$($u.Name)': Age $oldAge -> $Age"
            $u
        }
    }
}

# Alias så eksemplerne i opgaven virker:
# Get-User Peter | Set-User -Age 30
# Set-User -Name "Peter" -Age 30
Set-Alias -Name Set-User -Value Update-User -Scope Script

#endregion

#region Remove-User

function Remove-User {
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param(
        # Pipeline: Get-User Peter | Remove-User
        [Parameter(
            Mandatory = $true,
            ValueFromPipeline = $true,
            ParameterSetName = 'ByObject'
        )]
        [psobject]$InputObject,

        # Direkte: Remove-User -Name "Peter","Pia"
        [Parameter(
            Mandatory = $true,
            Position = 0,
            ParameterSetName = 'ByName'
        )]
        [string[]]$Name
    )

    process {
        $targets = @()

        if ($PSCmdlet.ParameterSetName -eq 'ByObject') {
            $targets += $InputObject
        }
        else {
            foreach ($n in $Name) {
                $found = $script:Users | Where-Object { $_.Name -eq $n }
                if (-not $found) {
                    Write-Error "User '$n' blev ikke fundet."
                }
                else {
                    $targets += $found
                }
            }
        }

        foreach ($t in $targets) {
            if ($PSCmdlet.ShouldProcess($t.Name, "Remove user")) {
                $script:Users = $script:Users | Where-Object { $_.Name -ne $t.Name }
                $t
            }
        }
    }
}

#endregion

#region Export-Users

function Export-Users {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Path
    )

    # Opret fil hvis den ikke findes
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType File -Path $Path -Force | Out-Null
    }

    $json = $script:Users | ConvertTo-Json -Depth 3
    $json | Set-Content -Path $Path

    Write-Verbose "Eksporterede $($script:Users.Count) brugere til '$Path'"
}

#endregion

#region Import-Users

function Import-Users {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Error "Filen '$Path' blev ikke fundet."
        return
    }

    $raw = Get-Content -Path $Path -Raw
    if (-not $raw) {
        Write-Verbose "Filen '$Path' er tom. Ingen brugere importeret."
        return
    }

    $imported = $raw | ConvertFrom-Json

    # Håndter både enkelt objekt og array
    if ($imported -isnot [System.Collections.IEnumerable]) {
        $imported = @($imported)
    }

    foreach ($u in $imported) {
        if (-not $u.Name) { continue }

        if ($script:Users.Name -contains $u.Name) {
            # Merge uden at overskrive → skip
            Write-Verbose "Springer '$($u.Name)' over (findes allerede)."
            continue
        }

        $user = [PSCustomObject]@{
            Name = $u.Name
            Age  = $u.Age
        }

        $script:Users += $user
        Write-Verbose "Importerede bruger '$($u.Name)'"
    }
}

#endregion
