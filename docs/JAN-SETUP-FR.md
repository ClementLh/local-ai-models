# Connecter Jan à ton IA locale — Windows

Ce guide configure Jan comme interface graphique pour le serveur llama.cpp déjà lancé par `scripts/start-local-server.ps1`.

> **Sécurité en environnement professionnel :** utilise Jan et les exécutables téléchargés uniquement si la politique informatique de ton entreprise l'autorise. Le fait que le serveur écoute en local ne constitue pas à lui seul une autorisation d'utiliser du code propriétaire ou des données professionnelles. Respecte les règles internes avant de coller du code dans l'interface.

## Alternative recommandée : interface Web intégrée à llama.cpp

Si tu ne peux pas installer Jan (par exemple parce que les fichiers `.exe` sont bloqués), commence par cette solution : la distribution llama.cpp peut fournir sa propre interface de chat dans le navigateur. Elle ne nécessite pas d'installation supplémentaire.

1. Démarre ton serveur avec le raccourci **Start Local AI**.
2. Laisse la fenêtre PowerShell ouverte.
3. Ouvre Edge ou Chrome sur le PC professionnel.
4. Va à l'adresse :

   `http://127.0.0.1:9931`

Tu devrais voir l'interface Web de llama.cpp et pouvoir discuter avec le modèle déjà chargé. L'interface et l'API utilisent le même serveur local : aucun token facturé ni compte distant n'est nécessaire.

Si la page ne s'affiche pas :
- Vérifie que le serveur est toujours actif dans la fenêtre PowerShell.
- Vérifie l'adresse `http://127.0.0.1:9931` (sans `/v1`).
- Essaie `http://localhost:9931`.
- Si tu obtiens une erreur ou une page vide, relève le message affiché dans le navigateur et les dernières lignes de la fenêtre PowerShell. Certaines anciennes distributions ou archives personnalisées peuvent ne pas embarquer les fichiers de l'interface Web.

**Confidentialité :** l'adresse `127.0.0.1` désigne le PC lui-même. Le serveur du dépôt est configuré pour écouter uniquement sur cette interface locale, pas sur le réseau de l'entreprise.

---

## 1. Télécharger Jan

1. Ouvre le dépôt officiel : https://github.com/janhq/jan
2. Va dans **Releases** : https://github.com/janhq/jan/releases
3. Télécharge l'installateur Windows x64 correspondant à ton poste.
4. Vérifie que le fichier provient bien du dépôt officiel `janhq/jan`.
5. Installe et ouvre Jan, sous réserve des règles de ton entreprise.

Jan est uniquement l'interface dans cette configuration. Le calcul du modèle reste effectué par le serveur llama.cpp que tu as déjà installé.

## 2. Créer le raccourci de démarrage du serveur

Après avoir récupéré la dernière version de ce dépôt, ouvre PowerShell dans le dossier `local-ai-models` et exécute :

```powershell
$Base = Join-Path $env:USERPROFILE "Desktop\IA"
$ShortcutScript = Join-Path $Base "local-ai-models\scripts\create-desktop-shortcut.ps1"

powershell.exe -NoProfile -ExecutionPolicy Bypass -File $ShortcutScript -BasePath $Base
```

Le script crée **Start Local AI** sur le Bureau. Double-clique dessus avant d'ouvrir Jan. Une fenêtre PowerShell reste ouverte pendant que le serveur fonctionne ; ne la ferme pas. Pour arrêter le serveur, utilise `Ctrl+C` dans cette fenêtre.

Le paramètre `-ExecutionPolicy Bypass` est limité au processus PowerShell lancé par le raccourci ; il ne modifie pas la stratégie permanente du poste. Si une stratégie d'entreprise bloque le lancement, arrête-toi et demande une méthode approuvée au service informatique.

## 3. Ajouter le serveur local dans Jan

1. Démarre le serveur avec le raccourci **Start Local AI**.
2. Dans Jan, ouvre **Settings → Model Providers**.
3. Clique sur **Add Provider**.
4. Choisis le format **OpenAI-compatible**.
5. Renseigne :

| Champ | Valeur |
|---|---|
| Provider name | `Local llama.cpp` |
| Base URL | `http://127.0.0.1:9931/v1` |
| API key | `sk-no-key` |

La clé est un texte fictif non secret : le serveur local ne vérifie pas de clé API dans cette configuration. Clique sur **Create**.

Jan tente ensuite de récupérer les modèles depuis l'endpoint `/models`.

## 4. Sélectionner le modèle

Le lanceur transmet désormais à llama.cpp un alias correspondant au nom du fichier GGUF, sans son extension.

- Qwen : `Qwen3-4B-Q4_K_M`
- Granite : `granite-4.2-3b-Q4_K_M`

Dans Jan, sélectionne le modèle correspondant dans la liste du fournisseur **Local llama.cpp**.

Si Jan ne détecte pas automatiquement le modèle, ouvre la section **Models** de ce fournisseur, clique sur le bouton d'ajout (`+`) et ajoute manuellement l'identifiant exact ci-dessus. L'identifiant doit correspondre à l'alias affiché par le serveur.

Pour vérifier l'identifiant réellement publié par le serveur, ouvre une deuxième fenêtre PowerShell pendant que le serveur tourne :

```powershell
Invoke-RestMethod "http://127.0.0.1:9931/v1/models"
```

## 5. Premier test

Dans une nouvelle conversation Jan, sélectionne le fournisseur **Local llama.cpp** et le modèle Qwen. Teste avec une question courte, par exemple :

> Explique en français la différence entre `@Component` et `@Bean` dans Spring, avec un exemple concis.

Si Jan répond, la connexion est opérationnelle.

## 6. Réglages conseillés au départ

- Conserve le contexte serveur à 8 192 tokens pour commencer.
- Laisse les fonctions Tools désactivées au départ : la capacité de tool calling n'est pas garantie par défaut pour ce modèle et cette configuration.
- N'active pas de capacités image ou audio : les modèles GGUF installés ici sont utilisés comme modèles texte.
- Teste d'abord Qwen, puis Granite en arrêtant le serveur avec `Ctrl+C` et en le redémarrant avec le paramètre `-ModelPath` adapté si nécessaire.
- Garde la fenêtre du serveur ouverte pendant toute la session Jan.

## 7. Dépannage

**Connection refused / réseau inaccessible**
- Vérifie que la fenêtre du serveur est toujours ouverte.
- Vérifie l'adresse `http://127.0.0.1:9931/v1` et le port `9931`.
- Teste `Invoke-WebRequest http://127.0.0.1:9931/health`.

**Erreur 404**
- Vérifie que l'URL de base se termine bien par `/v1`.

**Aucun modèle listé**
- Exécute `Invoke-RestMethod "http://127.0.0.1:9931/v1/models"`.
- Ajoute manuellement l'identifiant retourné par l'API dans les modèles du fournisseur Jan.

**Le serveur démarre avec Granite au lieu de Qwen**
- Si plusieurs fichiers GGUF sont présents, le lanceur choisit Qwen par défaut.
- Pour choisir Granite explicitement, lance le script avec :
  ```powershell
  $Base = Join-Path $env:USERPROFILE "Desktop\IA"
  $StartScript = Join-Path $Base "local-ai-models\scripts\start-local-server.ps1"
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File $StartScript -BasePath $Base -ModelPath "$Base\Models\granite-4.2-3b-Q4_K_M.gguf"
  ```

## Références officielles

- Jan — dépôt GitHub et Releases : https://github.com/janhq/jan
- Jan — documentation des endpoints personnalisés : https://docs.jan.ai/desktop/remote-models/custom-endpoint
- llama.cpp — Releases : https://github.com/ggml-org/llama.cpp/releases
