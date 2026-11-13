$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$charsDir = Join-Path $PSScriptRoot "..\game\assets\models\characters"
$propsDir = Join-Path $PSScriptRoot "..\game\assets\models\props"
$texSubDir = Join-Path $charsDir "Textures"
$propsTexSubDir = Join-Path $propsDir "Textures"
$psxDir = Join-Path $PSScriptRoot "..\game\assets\models\psx_dungeon"
$psxTexDir = Join-Path $psxDir "Textures"
$kenneyDir = Join-Path $PSScriptRoot "..\game\assets\models\kenney_dungeon"
$kenneyTexDir = Join-Path $kenneyDir "Textures"

foreach ($dir in @($charsDir, $propsDir, $texSubDir, $propsTexSubDir, $psxDir, $psxTexDir, $kenneyDir, $kenneyTexDir)) {
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
}

Write-Host "=== 0. Sincronizando Packs Locales de ./assets (kenney_mini-dungeon & PSX_Dungeon) ==="
$localKenneyGlb = Join-Path $PSScriptRoot "..\assets\kenney_mini-dungeon\Models\GLB format"
if (Test-Path $localKenneyGlb) {
    Copy-Item -Path (Join-Path $localKenneyGlb "*.glb") -Destination $kenneyDir -Force
    Copy-Item -Path (Join-Path $localKenneyGlb "Textures\colormap.png") -Destination (Join-Path $kenneyTexDir "colormap.png") -Force
    Copy-Item -Path (Join-Path $localKenneyGlb "Textures\colormap.png") -Destination (Join-Path $kenneyDir "colormap.png") -Force
    Copy-Item -Path (Join-Path $localKenneyGlb "character-orc.glb") -Destination (Join-Path $charsDir "kenney_orc.glb") -Force
}

$localPsxModels = Join-Path $PSScriptRoot "..\assets\PSX_Dungeon\Models"
$localPsxTex = Join-Path $PSScriptRoot "..\assets\PSX_Dungeon\Textures"
if (Test-Path $localPsxModels) {
    Copy-Item -Path (Join-Path $localPsxModels "*.fbx") -Destination $psxDir -Force
}
if (Test-Path $localPsxTex) {
    Copy-Item -Path (Join-Path $localPsxTex "*.png") -Destination $psxTexDir -Force
    Copy-Item -Path (Join-Path $localPsxTex "*.png") -Destination $psxDir -Force
}

$headers = @{ "User-Agent" = "clone-ffcc-asset-fetcher" }

function Download-IfMissing($url, $destPath) {
    if (-not (Test-Path $destPath)) {
        Write-Host "  Descargando $(Split-Path $destPath -Leaf)..."
        Invoke-WebRequest -Uri $url -OutFile $destPath -Headers $headers
    }
}

Write-Host "=== 1. Modelos CC0 de Personajes (Kenney Starter Kit + KayKit Adventurers) ==="
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/KenneyNL/Starter-Kit-3D-Platformer/main/models/Textures/colormap.png" -OutFile (Join-Path $charsDir "colormap.png") -Headers $headers
Copy-Item -Path (Join-Path $charsDir "colormap.png") -Destination (Join-Path $texSubDir "colormap.png") -Force
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/KenneyNL/Starter-Kit-3D-Platformer/main/models/character.glb" -OutFile (Join-Path $charsDir "kenney_character.glb") -Headers $headers
Download-IfMissing "https://raw.githubusercontent.com/KenneyNL/Starter-Kit-3D-Platformer/main/models/coin.glb" (Join-Path $charsDir "kenney_coin.glb")

Download-IfMissing "https://raw.githubusercontent.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/main/addons/kaykit_character_pack_adventures/Characters/gltf/Knight.glb" (Join-Path $charsDir "kaykit_knight.glb")
Download-IfMissing "https://raw.githubusercontent.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0/main/addons/kaykit_character_pack_adventures/Textures/knight_texture.png" (Join-Path $charsDir "knight_texture.png")

Write-Host "=== 2. Modelos CC0 de Enemigos (KayKit Skeletons Pack) ==="
Download-IfMissing "https://raw.githubusercontent.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0/main/addons/kaykit_character_pack_skeletons/Characters/gltf/Skeleton_Minion.glb" (Join-Path $charsDir "kaykit_skeleton_minion.glb")
Download-IfMissing "https://raw.githubusercontent.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0/main/addons/kaykit_character_pack_skeletons/Characters/gltf/Skeleton_Warrior.glb" (Join-Path $charsDir "kaykit_skeleton_warrior.glb")
Download-IfMissing "https://raw.githubusercontent.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0/main/addons/kaykit_character_pack_skeletons/Textures/skeleton_texture.png" (Join-Path $charsDir "skeleton_texture.png")

Write-Host "=== 3. Modelos CC0 de Mazmorra, Cofre, Dummy y Loot (KayKit Dungeon Remastered) ==="
$dungBase = "https://raw.githubusercontent.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0/main/addons/kaykit_dungeon_remastered/Assets"
Download-IfMissing "$dungBase/texture/dungeon_texture.png" (Join-Path $propsDir "dungeon_texture.png")
Download-IfMissing "$dungBase/gltf/chest_gold.glb" (Join-Path $propsDir "kaykit_chest_gold.glb")
Download-IfMissing "$dungBase/gltf/barrel_large_decorated.gltf.glb" (Join-Path $propsDir "kaykit_barrel_dummy.glb")
Download-IfMissing "$dungBase/gltf/barrel_small.gltf.glb" (Join-Path $propsDir "kaykit_barrel_small.glb")
Download-IfMissing "$dungBase/gltf/coin.gltf.glb" (Join-Path $propsDir "kaykit_coin.glb")
Download-IfMissing "$dungBase/gltf/coin_stack_small.gltf.glb" (Join-Path $propsDir "kaykit_coin_stack.glb")
Download-IfMissing "$dungBase/gltf/bottle_A_labeled_green.gltf.glb" (Join-Path $propsDir "kaykit_potion_green.glb")
Download-IfMissing "$dungBase/gltf/bottle_B_brown.gltf.glb" (Join-Path $propsDir "kaykit_bottle_amber.glb")
Download-IfMissing "$dungBase/gltf/key.gltf.glb" (Join-Path $propsDir "kaykit_key.glb")

Write-Host "=== 4. Importando recursos 3D en Godot Headless ==="
$godotExe = "C:\Users\alexa\Desktop\Godot_v4.7.2-stable_win64_console.exe"
$projectDir = Join-Path $PSScriptRoot "..\game"
if (Test-Path $godotExe) {
    & $godotExe --headless --path $projectDir --import --quit
}

Write-Host "`nModelos CC0 listos e importados en game/assets/models:"
Get-ChildItem -Path (Join-Path $PSScriptRoot "..\game\assets\models") -Recurse -File -Include *.glb,*.png | Select-Object DirectoryName, Name, Length | Format-Table -AutoSize
