# Miniatures FiveM sur GitHub Pages

Cette version est statique : elle fonctionne sur GitHub Pages et affiche les PNG préparés par S4 Clothes Renderer. GitHub Pages ne lance pas PHP et ne fournit pas de formulaire d’envoi; les fichiers se publient dans le dépôt GitHub.

## 1. Créer le dépôt

1. Crée un dépôt **public** sur GitHub, par exemple `miniatures-fivem`.
2. Copie dans le dépôt `index.html`, `.nojekyll`, `images/manifest.json` et `prepare-github-pages.ps1`.
3. Dans les paramètres du dépôt, ouvre **Pages**. Choisis le déploiement depuis la branche `main` et le dossier `/ (root)`.
4. Attends que GitHub affiche l’adresse du site, généralement `https://TON-PSEUDO.github.io/miniatures-fivem/`.

Le dépôt doit être public pour utiliser Pages gratuitement. Tout ce qui s’y trouve, y compris les miniatures, sera visible par tous. N’y publie pas les fichiers du pack qui ne sont pas destinés à être publics.

## 2. Préparer les PNG

Dans S4 Clothes Renderer, choisis **Numéros du jeu** et **Une seule** couleur, puis lance le rendu.

Ouvre PowerShell dans le dossier du site et exécute :

```powershell
.\prepare-github-pages.ps1 -RendererOutput "C:\chemin\vers\le\dossier\de\sortie"
```

Le dossier indiqué doit contenir `male` et/ou `female`. Le script copie les PNG sous `images/` et crée `images/manifest.json` pour la galerie. Il ne supprime pas les anciens fichiers du site.

Pour ajouter un autre pack sans remplacer les images déjà publiées, donne-lui un identifiant unique. Ses images seront rangées séparément et ajoutées au catalogue, avec un filtre par pack sur le site :

```powershell
.\prepare-github-pages.ps1 -RendererOutput "C:\chemin\vers\le\dossier\de\sortie" -PackId "rm-drip-v4"
```

Le dossier de sortie doit contenir les images rendues à partir des ressources actives et du `refs.json` correspondant. L'identifiant doit être en minuscules et utiliser uniquement des lettres, chiffres et tirets. Réutiliser le même identifiant met à jour ce pack seulement; les autres entrées du catalogue sont conservées.

Publie ensuite les dossiers `images/male` et `images/female`, ainsi que `images/packs` si tu as ajouté des packs nommés, le fichier `images/manifest.json`, puis `index.html` si c’est la première publication. Pour beaucoup de fichiers, GitHub Desktop est plus pratique que l’envoi fichier par fichier depuis le navigateur.

## 3. Utiliser une image dans le magasin

Une image par exemple `images/male/11/42.png` aura cette adresse :

```text
https://TON-PSEUDO.github.io/miniatures-fivem/images/male/11/42.png
```

Remplace le pseudo et `miniatures-fivem` par ceux de ton site. Pour que le magasin utilise cette structure d’images, adapte la fonction `getDefaultImage` dans ton `config.lua` :

```lua
local IMAGE_BASE = "https://TON-PSEUDO.github.io/miniatures-fivem/images"
local slotByCategory = {
    Vestes = "11", Tshirt = "8", Pantalons = "4", Chaussures = "6",
    Bras = "3", Autocollants = "10", Chaines = "7", Masques = "1",
    Chapeaux = "prop_0", Lunettes = "prop_1", Oreilles = "prop_2",
    Montres = "prop_6", Bracelets = "prop_7", Sacs = "5", Gilets = "9"
}

local function getDefaultImage(category, itemValue, isMale)
    local slot = slotByCategory[category]
    if not slot then return IMAGE_BASE .. "/inconnu.png" end
    local sex = isMale and "male" or "female"
    return string.format("%s/%s/%s/%d.png", IMAGE_BASE, sex, slot, itemValue)
end
```

Remplace `TON-PSEUDO` et `miniatures-fivem` par les valeurs de ton dépôt. Les PNG hébergés sont uniquement des aperçus : les fichiers de vêtements restent dans les ressources de ton serveur FiveM.

Pour une image d'un pack nommé, ajoute son identifiant au chemin, par exemple :

```text
https://TON-PSEUDO.github.io/miniatures-fivem/images/packs/rm-drip-v4/male/11/42.png
```

Pour le serveur actuel, le catalogue principal combine le rendu complet de S4 Clothes Renderer et les 932 miniatures RM Drip. Elles utilisent les chemins habituels `/images/<sexe>/<emplacement>/<numéro>.png`; en cas de numéro partagé, la miniature RM Drip est prioritaire. Le manifeste liste 8 392 chemins uniques. Garde les plages `publishedImageRanges` de `config.lua` synchronisées avec les images présentes dans ce manifeste.
