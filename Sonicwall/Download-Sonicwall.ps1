function Download-AppxPackage {
    [CmdletBinding()]
    param (
      [string]$PackageFamilyName,
      [string]$Path
    )

      process {
        $WebResponse = Invoke-WebRequest -Method 'POST' -Uri 'https://store.rg-adguard.net/api/GetFiles' -Body "type=PackageFamilyName&url=$($PackageFamilyName)&ring=Retail&lang=en-US" -ContentType 'application/x-www-form-urlencoded' -UseBasicParsing
        $LinksMatch = $WebResponse.Links | where {$_ -like '*_x64*.appx*'} | Select-String -Pattern '(?<=a href=").+(?=" r)'
        $DownloadLinks = @($LinksMatch.matches.Value)

        for ($i = 1; $i -le $DownloadLinks.Count; $i++) {
          Invoke-WebRequest -Uri $DownloadLinks[$i-1] -OutFile "$Path\$PackageFamilyName($i).appx"
        }
      }
    }
