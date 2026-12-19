# Guide d'installation locale hors ligne — Windows

Ce guide décrit l'installation sur un poste Windows sans accès à Hugging Face.

> **Poste professionnel :** vérifie que l'exécution de binaires téléchargés et l'utilisation de modèles locaux sont autorisées par ton entreprise. N'envoie aucun code propriétaire, secret, jeton ou donnée client au modèle sans autorisation explicite. Un serveur local n'est pas automatiquement approuvé par l'entreprise.

## 1. Organisation recommandée

Utilise cette organisation sous le Bureau :

~~~text
IA\
├── local-ai-models\              # Ce dépôt GitHub
│   ├── scripts\join_model.py
│   └── configs\llama-server.ps1
├── Qwen3-4B-Q4_K_M.gguf.part-001
├── Qwen3-4B-Q4_K_M.gguf.part-002
├── SHA256.txt                     # checksum de la Release Qwen
├── llama-b13523-bin-wip-cpu.zip
├── llama.cpp\                     # archive extraite ici
└── Models\                        # modèles GGUF assemblés
~~~

Les fragments Qwen et son SHA256.txt doivent être ensemble. Ne mélange jamais les fragments ni les checksums de Qwen et Granite.

## 2. Définir les chemins

Ouvre PowerShell :

~~~powershell
$Base = "$env:USERPROFILE\Desktop\IA"
$Repo = Join-Path $Base "local-ai-models"
$Models = Join-Path $Base "Models"
New-Item -ItemType Directory -Force $Models | Out-Null
Test-Path "$Repo\scripts\join_model.py"
Test-Path "$Repo\configs\llama-server.ps1"
~~~

Les deux dernières commandes doivent afficher True. Si le dépôt est directement dans le dossier IA, et non dans IA\local-ai-models, utilise plutôt :

~~~powershell
$Repo = $Base
~~~

## 3. Extraire llama.cpp

L'archive CPU x64 téléchargée convient à une première installation sur un processeur AMD sans carte graphique dédiée. Les versions officielles sont publiées ici :
https://github.com/ggml-org/llama.cpp/releases

Si l'archive ZIP est dans le dossier IA, exécute :

~~~powershell
$Zip = Get-ChildItem $Base -File -Filter "*llama*b13523*cpu*.zip" | Select-Object -First 1
if (-not $Zip) { throw "Archive llama.cpp introuvable dans $Base. Vérifie son nom et son emplacement." }
$LlamaDir = Join-Path $Base "llama.cpp"
New-Item -ItemType Directory -Force $LlamaDir | Out-Null
Expand-Archive -LiteralPath $Zip.FullName -DestinationPath $LlamaDir -Force
$Server = Get-ChildItem $LlamaDir -Recurse -File -Filter "llama-server.exe" | Select-Object -First 1
if (-not $Server) { throw "llama-server.exe introuvable après extraction. Vérifie le contenu de l'archive." }
$Server.FullName
~~~

Conserve les DLL et les autres fichiers livrés dans l'archive. Ne déplace pas uniquement llama-server.exe.

## 4. Vérifier les fichiers Qwen

Les trois éléments suivants doivent se trouver ensemble dans le dossier IA :
- Qwen3-4B-Q4_K_M.gguf.part-001
- Qwen3-4B-Q4_K_M.gguf.part-002
- SHA256.txt téléchargé depuis la même Release Qwen.

Release Qwen :
https://github.com/ClementLh/local-ai-models/releases/tag/v1.0.0

Vérifie leur présence :

~~~powershell
Get-ChildItem $Base -File | Where-Object { $_.Name -like "Qwen3-4B*" -or $_.Name -eq "SHA256.txt" } | Select-Object Name, Length
~~~

## 5. Reconstituer Qwen et vérifier son intégrité

~~~powershell
python "$Repo\scripts\join_model.py" $Base "Qwen3-4B-Q4_K_M.gguf"
~~~

Le script concatène les fragments dans l'ordre, vérifie qu'il n'en manque aucun, calcule le SHA-256 et le compare à l'entrée correspondante dans SHA256.txt. Il supprime le fichier reconstitué si la vérification échoue et refuse d'écraser un fichier existant.

En cas de succès, il affiche Verified puis Model ready. Le hash détecte une corruption ou un transfert incomplet par rapport au fichier original utilisé pour créer les fragments ; il ne prouve pas à lui seul l'authenticité de la source initiale.

Déplace ensuite le modèle :

~~~powershell
Move-Item "$Base\Qwen3-4B-Q4_K_M.gguf" $Models
~~~

## 6. Démarrer le serveur

Le script du dépôt a un chemin llama.cpp par défaut en C:\\IA\\llama.cpp. Comme l'installation est sous le Bureau, passe le chemin trouvé après extraction.

**Important — si PowerShell indique que le script n'est pas signé**, n'essaie pas de modifier la stratégie de sécurité du poste. Depuis une fenêtre PowerShell ouverte dans le dossier IA, utilise la commande ci-dessous. Elle demande à cette nouvelle instance PowerShell d'appliquer Bypass uniquement à son processus :

~~~powershell
$Server = (Get-ChildItem "$Base\\llama.cpp" -Recurse -File -Filter "llama-server.exe" | Select-Object -First 1).FullName
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$Repo\\configs\\llama-server.ps1" -ModelPath "$Models\\Qwen3-4B-Q4_K_M.gguf" -ServerPath $Server
~~~
----> J'ai cette erreur lors de l'exécution : 
PS C:\Users\LHENORCL\Desktop\IA> powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$Repo\configs\llama-server.ps1" -ModelPath "$Models\Qwen3-4B-Q4_K_M.gguf" -ServerPath $Server
L'argument « \configs\llama-server.ps1 » du paramètre -File n'existe pas. Indiquez le chemin d'accès vers un fichier « .ps1 » existant pour l'argument du paramètre -File.
Windows PowerShell
Copyright (C) Microsoft Corporation. All rights reserved.

Voici ma conf 
<img width="968" height="517" alt="image" src="https://github.com/user-attachments/assets/06c944c7-9ff4-420b-823f-d306f1be75b5" />

Si le dépôt est directement dans IA, vérifie que tu as bien défini $Repo = $Base dans la section 2.

Si l'entreprise impose une stratégie via MachinePolicy ou UserPolicy, le paramètre Bypass peut être ignoré ou refusé. Ne tente pas de contourner une stratégie imposée par l'entreprise : contacte le service informatique ou demande une méthode d'exécution approuvée. Tu peux consulter les stratégies avec :

~~~powershell
Get-ExecutionPolicy -List
~~~

Paramètres par défaut du serveur :
- CPU uniquement (aucune couche GPU) ;
- contexte de 8 192 tokens ;
- 6 threads CPU ;
- écoute sur 127.0.0.1 uniquement ;
- port 9931.

Laisse cette fenêtre ouverte pendant l'utilisation. Arrête le serveur avec Ctrl+C.

## 7. Tester le serveur

Dans une deuxième fenêtre PowerShell :

~~~powershell
Invoke-WebRequest "http://127.0.0.1:9931/health"
~~~

Puis teste une requête de chat :

~~~powershell
$body = @{
    model = "local-model"
    messages = @(
        @{ role = "user"; content = "Explain in French what dependency injection is in Spring, with a short Java example." }
    )
    temperature = 0.2
    max_tokens = 500
} | ConvertTo-Json -Depth 6

Invoke-RestMethod -Uri "http://127.0.0.1:9931/v1/chat/completions" -Method Post -ContentType "application/json" -Body $body
~~~

## 8. Installer Granite séparément

Release Granite :
https://github.com/ClementLh/local-ai-models/releases/tag/granite-4.2-3b-q4km

Télécharge les deux fragments Granite et son propre SHA256.txt dans IA\Granite-transfer. Ne réutilise pas le SHA256.txt de Qwen.

~~~powershell
python "$Repo\scripts\join_model.py" "$Base\Granite-transfer" "granite-4.2-3b-Q4_K_M.gguf"
Move-Item "$Base\Granite-transfer\granite-4.2-3b-Q4_K_M.gguf" $Models
~~~

Arrête le serveur Qwen avec Ctrl+C puis démarre Granite :

~~~powershell
& "$Repo\configs\llama-server.ps1" -ModelPath "$Models\granite-4.2-3b-Q4_K_M.gguf" -ServerPath $Server
~~~

## 9. Comparer les modèles

Donne exactement les mêmes consignes aux deux modèles :
1. Expliquer une classe Java/Spring et relever les risques concrets.
2. Refactoriser une méthode sans modifier son comportement public.
3. Écrire des tests unitaires JUnit ciblés.
4. Analyser un composant Angular et proposer une correction minimale.
5. Retourner uniquement un diff unifié.

Évalue l'exactitude, le respect des consignes, les APIs inventées, la qualité du code, la vitesse et la mémoire consommée. Compile et exécute les tests du code proposé. Ne choisis pas sur une seule réponse.

## 10. Dépannage

**Python non reconnu :** exécute python --version et vérifie l'installation/PATH.

**Fragments manquants :** vérifie que tous les fragments numérotés et le checksum du même modèle sont présents. Ne renomme pas les fragments.

**SHA-256 mismatch :** ne conserve pas le GGUF produit. Le script le supprime automatiquement. Télécharge à nouveau les fragments et le checksum depuis la même Release.

**llama-server.exe introuvable :** vérifie que l'archive a été extraite, puis relance :
~~~powershell
Get-ChildItem "$Base\llama.cpp" -Recurse -Filter "llama-server.exe"
~~~

**Erreur de DLL :** conserve les fichiers fournis avec l'archive. Certaines distributions peuvent nécessiter Microsoft Visual C++ Redistributable x64. Sur un poste géré, demande au service informatique avant toute installation.

**Performances faibles :** l'inférence se fait sur CPU. Commence avec les paramètres par défaut avant de modifier le nombre de threads ou le contexte.

## Références

- Qwen3-4B GGUF : https://huggingface.co/Qwen/Qwen3-4B-GGUF
- Release Qwen : https://github.com/ClementLh/local-ai-models/releases/tag/v1.0.0
- IBM Granite 4.2 3B GGUF : https://huggingface.co/ibm-granite/granite-4.2-3b-GGUF
- Release Granite : https://github.com/ClementLh/local-ai-models/releases/tag/granite-4.2-3b-q4km
- Releases llama.cpp : https://github.com/ggml-org/llama.cpp/releases
