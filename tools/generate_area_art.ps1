param(
	[string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
)

Add-Type -AssemblyName System.Drawing
Add-Type -Path (Join-Path $PSScriptRoot 'WorldArtGenerator.cs') -ReferencedAssemblies 'System.Drawing.dll'
[BabyDragonAreaArt.WorldArtGenerator]::Generate($ProjectRoot)
