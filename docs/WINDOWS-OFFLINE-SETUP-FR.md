# Installation locale hors ligne — Windows

Ce guide prépare et démarre llama.cpp sur un poste Windows, sans dépendre de variables PowerShell préalablement définies.

> **Poste professionnel :** vérifie que l'exécution de binaires téléchargés et l'utilisation de modèles locaux sont autorisées par ton entreprise. N'envoie aucun code propriétaire, secret, jeton ou donnée client au modèle sans autorisation explicite. Un serveur local n'est pas automatiquement approuvé par l'entreprise.

## 1. Organisation des fichiers

L'organisation recommandée est la suivante (le dépôt peut aussi être directement dans le dossier `IA`) :

~~~text
IA\
├── local-ai-models\              # dépôt GitHub
│   ├── scripts\
│   │   ├── join_model.py
│   │   └── start-local-server.ps1
│   └── configs\llama-server.ps1
├── Qwen3-4B-Q4_K_M.gguf.part-001
├── Qwen3-4B-Q4_K_M.gguf.part-002
├── SHA256.txt                     # checksum de la Release Qwen
├── llama-b13523-bin-wip-cpu.zip
└── Models\                        # modèle GGUF reconstitué
~~~

Les fragments Qwen et le fichier `SHA256.txt` de la Release Qwen doivent être ensemble. Ne mélange pas les fragments ni les checksums de Qwen et Granite.

## 2. Vérifier les fichiers et reconstituer Qwen

Ouvre PowerShell et exécute ce bloc. Il suppose que ton dossier de transfert est `%USERPROFILE%\Desktop\IA` et que le dépôt est dans `IA\local-ai-models`. Si le dépôt est directement dans `IA`, le script le détectera également.

~~~powershell
$Base = Join-Path $env:USERPROFILE "Desktop\IA"
$JoinScript = Get-ChildItem -LiteralPath $Base -Recurse -File -Filter "join_model.py" | Select-Object -First 1
if (-not $JoinScript) { throw "join_model.py introuvable. Vérifie que le dépôt local-ai-models est bien dans $Base." }

Get-ChildItem -LiteralPath $Base -File | Where-Object {
    $_.Name -like "Qwen3-4B*.part-*" -or $_.Name -eq "SHA256.txt"
} | Select-Object Name, Length

python $JoinScript.FullName $Base "Qwen3-4B-Q4_K_M.gguf"
if ($LASTEXITCODE -ne 0) { throw "La reconstitution ou la vérification SHA-256 a échoué." }

$Models = Join-Path $Base "Models"
New-Item -ItemType Directory -Force -Path $Models | Out-Null
Move-Item -LiteralPath (Join-Path $Base "Qwen3-4B-Q4_K_M.gguf") -Destination $Models
~~~

Le script vérifie les fragments et compare le SHA-256 du fichier reconstitué à celui du fichier `SHA256.txt` fourni avec la même Release. En cas d'échec, ne conserve pas le modèle produit et télécharge à nouveau les fichiers. Cette comparaison détecte une corruption de transfert ; elle ne prouve pas à elle seule l'authenticité de la source initiale.

Release Qwen : https://github.com/ClementLh/local-ai-models/releases/tag/v1.0.0

## 3. Extraire llama.cpp

Télécharge l'archive Windows CPU x64 depuis les Releases officielles :
https://github.com/ggml-org/llama.cpp/releases

Place l'archive ZIP dans le dossier `IA`. Le script de démarrage cherchera automatiquement `llama-server.exe` et, si nécessaire, extraira la première archive ZIP correspondant à `*llama*cpu*.zip` dans `IA\llama.cpp`.

Si l'extraction automatique ne fonctionne pas, extrais manuellement l'archive dans `IA\llama.cpp` en conservant tous les fichiers et DLL livrés ensemble.

## 4. Démarrer le serveur — commande à utiliser

Copie-colle le bloc complet dans PowerShell. Il retrouve le script de démarrage même si le dépôt est directement dans `IA` ou dans `IA\local-ai-models`. Tu n'as pas à définir `$Repo`, `$Models` ou `$Server`.

~~~powershell
$Base = Join-Path $env:USERPROFILE "Desktop\IA"
$StartScript = Get-ChildItem -LiteralPath $Base -Recurse -File -Filter "start-local-server.ps1" | Select-Object -First 1
if (-not $StartScript) { throw "start-local-server.ps1 introuvable. Vérifie que le dépôt est bien récupéré dans $Base." }

$StartPath = $StartScript.FullName
Write-Host "Script de démarrage : $StartPath"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $StartPath -BasePath $Base
~~~


--------> Erreur lors du lancement du script : 

PS C:\Users\LHENORCL\Desktop\IA> powershell.exe -NoProfile -ExecutionPolicy Bypass -File $StartPath -BasePath $Base
Installation folder : C:\Users\LHENORCL\Desktop\IA
Repository          : C:\Users\LHENORCL\Desktop\IA\local-ai-models

Model  : C:\Users\LHENORCL\Desktop\IA\Models\Qwen3-4B-Q4_K_M.gguf
Server : C:\Users\LHENORCL\Desktop\IA\llama-b13523-bin-win-cpu-x64\llama-server.exe
API    : http://127.0.0.1:9931/v1
Health : http://127.0.0.1:9931/health

& : Impossible de charger le fichier C:\Users\LHENORCL\Desktop\IA\local-ai-models\configs\llama-server.ps1. Le fichier
C:\Users\LHENORCL\Desktop\IA\local-ai-models\configs\llama-server.ps1 n’est pas signé numériquement. Vous ne pouvez
pas exécuter ce script sur le système actuel. Pour plus d’informations sur l’exécution de scripts et la définition de
stratégies d’exécution, voir la rubrique about_Execution_Policies à l’adresse
https://go.microsoft.com/fwlink/?LinkID=135170.
Au caractère C:\Users\LHENORCL\Desktop\IA\local-ai-models\scripts\start-local-server.ps1:97 : 3
+ & $Launcher -ModelPath $ModelPath -ServerPath $ServerPath -ContextSiz ...
+   ~~~~~~~~~
    + CategoryInfo          : Erreur de sécurité : (:) [], ParentContainsErrorRecordException
    + FullyQualifiedErrorId : UnauthorizedAccess
Le script :
- retrouve le dépôt à partir de son propre emplacement ;
- recherche le modèle GGUF reconstitué (il privilégie Qwen s'il y a aussi Granite) ;
- retrouve `llama-server.exe` ou extrait l'archive CPU ZIP si elle est présente ;
- vérifie les chemins puis lance directement l'exécutable natif avec les paramètres documentés ci-dessous.

**Correction signature PowerShell :** le script de démarrage n'appelle plus `configs\llama-server.ps1`. Il passe directement les arguments à `llama-server.exe`, ce qui évite qu'un deuxième script PowerShell non signé soit bloqué pendant le démarrage.

Pour choisir explicitement un modèle si plusieurs sont présents, ajoute `-ModelPath "CHEMIN_COMPLET_DU_MODELE.gguf"` à la commande `powershell.exe`. Exemple :

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $StartPath -BasePath $Base -ModelPath "$Base\Models\granite-4.2-3b-Q4_K_M.gguf"
~~~

**Politique d'exécution :** `-ExecutionPolicy Bypass` s'applique à cette nouvelle instance PowerShell uniquement ; cela ne modifie pas la stratégie permanente du poste. Si une stratégie d'entreprise (`MachinePolicy` ou `UserPolicy`) bloque l'exécution, ne cherche pas à la contourner. Vérifie les paramètres avec :

~~~powershell
Get-ExecutionPolicy -List
~~~

Si la politique est imposée, demande au service informatique une méthode approuvée pour exécuter le script.

## 5. Tester et arrêter le serveur

Laisse la première fenêtre PowerShell ouverte. Le serveur écoute uniquement sur la machine locale :

- API compatible OpenAI : `http://127.0.0.1:9931/v1`
- Contrôle de santé : `http://127.0.0.1:9931/health`

Dans une deuxième fenêtre PowerShell :

~~~powershell
Invoke-WebRequest "http://127.0.0.1:9931/health"
~~~

Teste ensuite une requête de chat :

~~~powershell
$Body = @{
    model = "local-model"
    messages = @(
        @{ role = "user"; content = "Explain in French what dependency injection is in Spring, with a short Java example." }
    )
    temperature = 0.2
    max_tokens = 500
} | ConvertTo-Json -Depth 6

Invoke-RestMethod -Uri "http://127.0.0.1:9931/v1/chat/completions" -Method Post -ContentType "application/json" -Body $Body
~~~

Arrête le serveur avec `Ctrl+C` dans la première fenêtre.

## 6. Paramètres de démarrage

Valeurs par défaut du lanceur :

- CPU uniquement (`--n-gpu-layers 0`) ;
- contexte de 8 192 tokens ;
- 6 threads CPU ;
- écoute sur `127.0.0.1` uniquement ;
- port 9931.

Tu peux ajuster le contexte ou le nombre de threads en passant `-ContextSize` et `-Threads` au script `start-local-server.ps1`. Commence par les valeurs par défaut et mesure les performances avant de les modifier.

## 7. Ajouter Granite

Release Granite : https://github.com/ClementLh/local-ai-models/releases/tag/granite-4.2-3b-q4km

Télécharge les deux fragments Granite et le fichier `SHA256.txt` correspondant dans un dossier séparé, par exemple `IA\Granite-transfer`. N'utilise pas le checksum Qwen.

~~~powershell
$Base = Join-Path $env:USERPROFILE "Desktop\IA"
$JoinScript = Get-ChildItem -LiteralPath $Base -Recurse -File -Filter "join_model.py" | Select-Object -First 1
python $JoinScript.FullName (Join-Path $Base "Granite-transfer") "granite-4.2-3b-Q4_K_M.gguf"
if ($LASTEXITCODE -ne 0) { throw "La reconstitution Granite a échoué." }

$Models = Join-Path $Base "Models"
Move-Item (Join-Path $Base "Granite-transfer\granite-4.2-3b-Q4_K_M.gguf") $Models
~~~

Arrête le serveur en cours avec `Ctrl+C`, puis relance le script de démarrage en indiquant explicitement le modèle Granite avec `-ModelPath` (voir l'exemple de la section 4).

## 8. Raccourci Bureau et interface graphique Jan

Pour créer un raccourci **Start Local AI** sur le Bureau, exécute :

~~~powershell
$Base = Join-Path $env:USERPROFILE "Desktop\IA"
$ShortcutScript = Join-Path $Base "local-ai-models\scripts\create-desktop-shortcut.ps1"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File $ShortcutScript -BasePath $Base
~~~

Double-clique ensuite sur le raccourci pour démarrer le serveur. Laisse la fenêtre PowerShell ouverte pendant l'utilisation ; arrête le serveur avec `Ctrl+C`.

Pour utiliser une interface graphique, installe Jan depuis son dépôt officiel et suis le guide détaillé [docs/JAN-SETUP-FR.md](JAN-SETUP-FR.md). Le fournisseur Jan doit être configuré en OpenAI-compatible avec l'URL `http://127.0.0.1:9931/v1`.

## 9. Dépannage

**Le script de démarrage est introuvable :** vérifie que le dépôt a bien été téléchargé dans `%USERPROFILE%\Desktop\IA`. La commande de démarrage recherche le script dans tous les sous-dossiers.

**Aucun fichier GGUF trouvé :** les fragments `.part-001`, `.part-002`, etc. ne sont pas utilisables directement. Reprends la section 2 et vérifie que le fichier assemblé se trouve dans `IA\Models`.

**SHA-256 mismatch :** ne conserve pas le fichier reconstitué. Télécharge à nouveau tous les fragments et le checksum de la même Release.

**llama-server.exe introuvable :** vérifie que l'archive CPU ZIP est présente dans `IA`, ou extrais-la manuellement dans `IA\llama.cpp`.

**Erreur de DLL :** conserve les fichiers fournis avec l'archive. Certaines distributions peuvent nécessiter Microsoft Visual C++ Redistributable x64. Sur un poste géré, demande au service informatique avant toute installation.

**Performances faibles :** l'inférence se fait sur CPU. Commence avec les paramètres par défaut avant de modifier le nombre de threads ou le contexte.

----> 
Exemple des dernières lignes d'exécution 

4.01.842.677 I slot print_timing: id  0 | task 0 | prompt eval time =     322.08 ms /    20 tokens (   16.10 ms per token,    62.10 tokens per second)
4.01.842.684 I slot print_timing: id  0 | task 0 |        eval time =  212829.88 ms /  2461 tokens (   86.52 ms per token,    11.56 tokens per second)
4.01.842.685 I slot print_timing: id  0 | task 0 |       total time =  213151.96 ms /  2481 tokens
4.01.842.686 I slot print_timing: id  0 | task 0 |    graphs reused =       2451
4.01.842.687 I slot print_timing: id  0 | task 0 |   graph reallocs =          0    /     0        (same size) / (changed size)
4.01.842.715 I slot      release: id  0 | task 0 | stop processing: n_tokens = 2480, truncated = 0

Je trouve le raisonnement très long pour la simplicité de la question


### Réduire fortement le temps de réponse de Qwen3

Qwen3 peut produire un long raisonnement interne avant sa réponse. Pour l'usage courant (questions Java, explications simples, petites corrections), le script de démarrage désactive maintenant ce mode avec `--reasoning off`. Cela ne change pas le modèle ni sa vitesse de génération brute ; cela évite surtout de générer des centaines ou milliers de tokens de réflexion inutiles pour les questions simples.

Pour récupérer cette modification :

```powershell
cd "$env:USERPROFILE\Desktop\IA\local-ai-models"
git pull origin main
```

Arrête l'ancien serveur avec `Ctrl+C`, puis relance **Start Local AI**. Au démarrage, vérifie dans les logs que le template indique que le raisonnement est désactivé (selon la version, une ligne du type `thinking = 0`).

Si le serveur refuse de démarrer avec une erreur indiquant que `--reasoning` est une option inconnue, vérifie les options disponibles avec :

```powershell
& "$((Get-ChildItem "$env:USERPROFILE\Desktop\IA" -Recurse -Filter llama-server.exe | Select-Object -First 1).FullName)" --help | Select-String -Pattern "reasoning"
```

Ne modifie pas les paramètres CPU tant que ce test n'a pas été fait : les mesures actuelles montrent déjà environ 11,56 tokens/s. Le principal problème observé était la génération excessive (2 461 tokens pour une question très simple), pas le traitement initial du prompt.

------------- Intégration proxyAI

{
    "models":  [
                   {
                       "name":  "Qwen3-4B-Q4_K_M",
                       "model":  "Qwen3-4B-Q4_K_M",
                       "modified_at":  "",
                       "size":  "",
                       "digest":  "",
                       "type":  "model",
                       "description":  "",
                       "tags":  [
                                    ""
                                ],
                       "capabilities":  [
                                            "completion"
                                        ],
                       "parameters":  "",
                       "details":  {
                                       "parent_model":  "",
                                       "format":  "gguf",
                                       "family":  "",
                                       "families":  [
                                                        ""
                                                    ],
                                       "parameter_size":  "",
                                       "quantization_level":  ""
                                   }
                   }
               ],
    "object":  "list",
    "data":  [
                 {
                     "id":  "Qwen3-4B-Q4_K_M",
                     "aliases":  [
                                     "Qwen3-4B-Q4_K_M"
                                 ],
                     "tags":  [

                              ],
                     "object":  "model",
                     "architecture":  {
                                          "input_modalities":  [
                                                                   "text"
                                                               ],
                                          "output_modalities":  [
                                                                    "text"
                                                                ]
                                      },
                     "created":  1797712887,
                     "owned_by":  "llamacpp",
                     "meta":  {
                                  "vocab_type":  2,
                                  "n_vocab":  151936,
                                  "n_ctx":  8192,
                                  "n_ctx_train":  40960,
                                  "n_embd":  2560,
                                  "n_params":  4022468096,
                                  "size":  2491323904,
                                  "ftype":  "Q4_K - Medium"
                              }
                 }
             ]
}
## Références

- Guide Jan et raccourci Bureau : [docs/JAN-SETUP-FR.md](JAN-SETUP-FR.md)
- Dépôt officiel Jan : https://github.com/janhq/jan
- Documentation Jan — endpoints personnalisés : https://docs.jan.ai/desktop/remote-models/custom-endpoint

- Qwen3-4B GGUF : https://huggingface.co/Qwen/Qwen3-4B-GGUF
- Release Qwen : https://github.com/ClementLh/local-ai-models/releases/tag/v1.0.0
- IBM Granite 4.2 3B GGUF : https://huggingface.co/ibm-granite/granite-4.2-3b-GGUF
- Release Granite : https://github.com/ClementLh/local-ai-models/releases/tag/granite-4.2-3b-q4km
- Releases llama.cpp : https://github.com/ggml-org/llama.cpp/releases
