# Nouveautés de NihilityOS

## Janvier 2027 : mises à jour téléchargées à l'avance et Nihility Store plus clair
- Les mises à jour peuvent se télécharger à l'avance, jamais pendant un jeu : quand tu cliques, il ne reste qu'à installer. C'est coupé par défaut : le choix est dans la roue de Nihility Center. Ça prend jusqu'à 10 Go en attendant.
- Nihility Store : une seule carte par appli, même si elle existe à plusieurs endroits, avec la source recommandée.
- Avec Noctalia : si l'écran s'éteint pendant que le PC demande ton mot de passe, tu peux recommencer. Avant, la fenêtre ne revenait plus jamais.
- L'installateur te dit de noter ta clé BitLocker avant de désactiver Secure Boot, si tu as Windows.
- 150 Mo de moins sur le disque : la documentation web des paquets n'est plus installée. Les pages `man` restent.

## 1er janvier 2027 : « Bonne nuit », filet de sécurité au démarrage et installations plus sûres
- Nihility Gaming : la page « Ma rétro » met tes heures de jeu Steam sur une image à partager. Les heures comptent depuis le début, pas seulement cette année.
- « Bonne nuit », dans le lanceur d'applis : le PC finit tes téléchargements Steam, puis s'éteint ou se met en veille. Il attend aussi la fin d'une mise à jour. Pendant la dernière minute, une touche suffit pour l'arrêter.
- Filet de sécurité au démarrage : une version qui rate l'écran de connexion trois fois est laissée de côté, et le PC en démarre une autre tout seul. Il est coupé par défaut : mets `bootRescue = true;` dans vars.nix pour l'allumer.
- L'installateur a un mini-jeu autour du trou noir pour passer le temps, et de vraies photos de DMS et de Noctalia pour choisir.
- Si une installation rate, un code à scanner avec ton téléphone prépare ta demande d'aide. Il ne contient que l'étape, le type de panne et ta carte graphique.
- Une petite partition de démarrage pleine ne bloque plus les mises à jour : les plus vieilles versions quittent le menu de démarrage. Celle que tu utilises reste toujours.
- Nihility Store : une installation continue même si tu fermes la fenêtre. Sans internet, la page te dit quoi faire et garde un bouton Réessayer.
- Nihility Customisation : un look complet revient en entier, dossiers de DMS compris.
- Nihility Center : le ménage ne propose plus de supprimer les données d'une appli que tu utilises encore. Les mails, mots de passe et portefeuilles ne sont jamais cochés d'avance.
- « Copier le rapport » cache plus d'infos privées, sans cacher l'erreur.
- L'installateur peut reprendre une installation coupée sans tout retélécharger. Il attend le retour d'internet et garde ton Wi-Fi.
- L'installateur prévient avant de commencer : Secure Boot, batterie, peu de mémoire. Il montre aussi le temps restant.
- Sur un petit écran, la barre ne cache plus le haut des applis Nihility. C'est pour les nouvelles installations.
- Avec DMS, le PC demande ton mot de passe quand il sort de veille, comme avec Noctalia. C'est pour les nouvelles installations : sinon, active-le dans les réglages de DMS, écran de verrouillage.
- Le clavier ne passe plus en QWERTY quand le fond d'écran change pendant que le PC est très occupé.
- Avec Noctalia : la barre reste ouverte quand la mémoire est pleine, et la recherche de fichiers de DMS ne tourne plus pour rien.
- NVIDIA avec Noctalia : quand la carte plante et se répare, le PC ne redémarre plus pour rien.
- Les traces de plantage tiennent vraiment dans 500 Mo, et un petit outil ne plante plus en cachette à chaque démarrage.

## 31 décembre 2026 : dossiers aux couleurs avec Noctalia et mises à jour plus rapides
- La case « Dossiers aux couleurs du fond d'écran » de Nihility Customisation marche maintenant aussi avec Noctalia. Tes dossiers changent à chaque fond d'écran, et entre sombre et clair.
- Ça marche avec Papirus, Breeze, Adwaita, Tela et Colloid. Les autres thèmes gardent leurs couleurs, et la page te le dit.
- Les looks complets gardent aussi ce choix avec Noctalia.
- Nos applis et DMS arrivent déjà construits. Ton PC les télécharge au lieu de les compiler, dès la mise à jour d'après celle-ci.

## 31 décembre 2026 : erreurs en clair, looks complets, réglages par jeu et limite de versions
- Quand une installation ou une mise à jour rate, nos applis disent pourquoi en mots simples, et quoi faire. Une faute dans ta config est montrée avec le fichier et la ligne.
- « Copier le rapport » prépare un texte pour demander de l'aide : l'erreur, les versions et ta carte graphique. Ton nom et ton dossier personnel sont enlevés. Relis-le avant de l'envoyer.
- Nihility Center, page Mises à jour : choisis combien de versions garder au maximum (3, 5, 10 ou toutes). Les plus vieilles partent toutes seules ; celle que tu utilises et celle d'avant restent toujours.
- Une petite notif te prévient quand une mise à jour est disponible, une seule fois par version. Un clic ouvre la page. Ça se coupe dans la notif ou dans la roue.
- Nihility Gaming : une page Jeux montre tes jeux Steam avec leur bannière. Clique sur un jeu pour lui donner son preset ou sa limite de FPS, sans rien toucher dans Steam. Ça marche avec Proton Wineland.
- Sur un PC fixe, le mode performance peut maintenant s'allumer seulement en jeu : Nihility Gaming, Presets, Puissance du PC. Sans rien changer, il reste toujours allumé, comme avant.
- Nihility Customisation : une page Dossiers. Choisis le thème de dossiers et d'icônes de tout ton PC, avec un aperçu de chacun. Douze autres s'installent en un clic.
- Avec DMS, une case met les dossiers aux couleurs du fond d'écran. Ton choix reste quand tu passes de DMS à Noctalia.
- Nihility Customisation : une page Looks complets. Donne un nom à ton look (fond d'écran, couleurs, dossiers, curseur, espaces et animations), remets-le en un clic, ou reviens à celui d'avant.
- Partage un look dans un fichier : ton pote l'ouvre dans la même page. Il n'y a dedans ni tes écrans, ni tes raccourcis, ni tes applis, et le fichier ne peut rien lancer.
- Un look fait avec DMS s'ouvre aussi avec Noctalia, et pareil entre Umbriel et Niri : ce qui n'existe pas chez toi est laissé de côté, et la page te le dit.
- Son : 48 kHz par défaut, donc moins de conversions. La musique en 44,1 ou 96 kHz garde son vrai format quand rien d'autre ne joue.
- Quand une appli plante, NihilityOS garde une trace sur ton PC, avec 500 Mo au maximum et pendant deux semaines. Ça aide à trouver les bugs.

## 31 décembre 2026 : DMS ou Noctalia, Nihility Hello, applis par défaut et cache graphique
- Nihility Customisation : un bouton DMS / Noctalia sous le nom de l'appli. Il change la barre, les menus, l'écran de connexion et les raccourcis, puis tu redémarres le PC.
- Tes réglages de DMS et de Noctalia sont gardés tous les deux : tu les retrouves en revenant.
- Avec Noctalia, l'explorateur de fichiers est maintenant Luciole, fait par la même équipe. Il prend les couleurs du fond d'écran, et sert aussi à ouvrir et enregistrer des fichiers dans les autres applis.
- Déjà sous Noctalia ? Luciole remplace Dux Files avec cette mise à jour. Si tu avais choisi un autre explorateur, il reste.
- Nouvelle appli, Nihility Hello : elle s'ouvre au premier démarrage d'une nouvelle installation. Elle règle les touches principales (lanceur, terminal, fichiers, navigateur...), puis les fait essayer une par une.
- Si NihilityOS est déjà installé, elle ne s'ouvre pas toute seule : elle est dans le lanceur d'applis.
- Nihility Center : une page Applis par défaut. Choisis ce qui ouvre tes images, vidéos, PDF..., ou extension par extension.
- Nihility Gaming : une page Cache graphique montre la place prise par les shaders de ta carte graphique et de chaque jeu Steam, et un bouton les vide. Tes jeux auront des stutters le temps de les refaire.
- Les cartes, les pop-ups et les menus de nos applis laissent voir un peu du fond d'écran, flouté. Plus tu montes la transparence dans la roue, plus ça se voit ; à 0 %, tout reste plein.
- Les menus ne sortent plus de la fenêtre.

## 31 décembre 2026 : des Proton toujours à jour
- Nihility Gaming : « Dernière version » installe le Proton le plus récent, dans l'édition que tu choisis (v3 par exemple). Tu le choisis une seule fois dans Steam, il se met à jour tout seul à l'ouverture de Nihility Gaming.
- Le gros bouton Installer prend maintenant l'édition choisie, plus toujours la normale.
- TwintailLauncher trouve aussi les Proton installés là, sans prendre de place en plus.

## 31 décembre 2026 : Nihility Gaming
- Nouvelle appli, Nihility Gaming. Page Proton : télécharge, mets à jour ou supprime Proton Wineland (celui qu'on conseille), CachyOS, GE et quelques autres. Steam, Heroic et Lutris les trouvent tout seuls.
- Page Presets : nos réglages pour ta carte graphique, à coller dans un jeu ou à activer partout, avec Proton Wineland.
- Une limite de FPS et un écran principal pour tous les jeux lancés avec Proton Wineland.
- Page Variables : à quoi sert chacune, en mots simples, rangées par problème.

## 31 décembre 2026 : retour à une ancienne version et trou noir au démarrage
- Page Mises à jour : la case « Versions » montre les versions gardées de ton système. Un bouton suffit pour revenir à l'une d'elles, et « Redémarre pour finir » s'affiche quand il le faut.
- Les vieilles versions se suppriment aussi depuis là. Stockage garde juste un bouton pour y aller.
- La console prend les couleurs de ton terminal.
- Les fenêtres et les menus de nos applis sont transparents et floutés.
- Au démarrage et à l'arrêt, un trou noir animé remplace les lignes de texte. Le menu de 5 secondes ne change pas. Échap montre le texte.

## 31 décembre 2026 : animations réparées et Matugen avec Noctalia
- Animations : Umbriel ne dit plus que la configuration est invalide. Un ancien fichier se nettoie au prochain changement sur la page Animations.
- Captures d'écran : un bouton pour choisir le dossier. Les raccourcis de DMS le suivent.
- Écrans : les réglages sont gardés aussi avec « Partir de rien ».
- Petite fenêtre : les textes ne sont plus écrasés.
- Avec Noctalia, la page Matugen montre maintenant toute la liste, avec une recherche, pour activer ou désactiver chaque appli. C'est la même liste que dans les réglages de Noctalia.
- Avec Noctalia, un ancien fichier de couleurs est remplacé sans copie. La page prévient avant.
- Les applis pas encore installées montrent leur vraie icône, cherchée en ligne quand elle existe.

## 31 décembre 2026 : la page Matugen et des réparations
- Nihility Customisation : nouvelle page Matugen, sous Animations. Choisis une appli et ses couleurs suivent le fond d'écran, avec 132 modèles sous DankMaterialShell. Avec Noctalia, un bouton ouvre sa propre page de modèles.
- Rien n'est activé tout seul. Les scripts d'un modèle sont annoncés avant, et l'ancien fichier de couleurs revient quand tu le désactives.
- L'erreur « home-manager » à la fin des mises à jour est réparée. Elle arrivait quand DMS changeait les icônes, et empêchait tes fichiers de se mettre à jour.
- Quand une appli remplace un de nos fichiers, le sien est gardé avec `.hm-bak` à la fin de son nom, et ne bloque plus rien.
- « Partir de rien » : Alt+Tab marche sur les nouvelles installations.

## 31 décembre 2026 : Nihility Customisation plus simple
- Une règle de fenêtre peut avoir plusieurs applis, avec leurs noms et leurs icônes.
- Nouvelle page Animations : la vitesse et le style des mouvements, à la place de « Tous les réglages ».
- Aperçu des curseurs, ceux de `~/.icons` compris.
- Raccourcis rangés par thème, avec des mots simples.
- Icônes dans Démarrage, et échelle des écrans jusqu'à 50 %.

## 31 décembre 2026 : Nihility Center devient trois applis
- Nihility Store : trouver et installer des applis, des flakes, des AppImages, des services et des bureaux.
- Nihility Center : les mises à jour, les sauvegardes, le stockage et l'état du système.
- Nihility Customisation : les réglages de Niri et Umbriel, écrans compris.
- Elles arrivent toutes seules avec cette mise à jour. Tes applis, tes réglages et tes raccourcis ne changent pas, et chaque appli peut ouvrir les autres.

## 31 décembre 2026 : régler Niri et Umbriel
- Nihility Center : nouvelle catégorie au nom du compositeur ouvert, Niri ou Umbriel. On y règle l'apparence, les fenêtres, les règles de fenêtres, le clavier et la souris, les raccourcis, le démarrage, les écrans, et tous les autres réglages. Chaque changement est vérifié par le compositeur et peut être annulé.
- Umbriel : le fond d'écran est flouté derrière Nihility Center sur les nouvelles installations. Sur un PC déjà installé, un bouton de la page Apparence l'active.
- Les nouveautés s'affichent dans la langue de Nihility Center.

## 31 décembre 2026 : la page Écrans
- Nihility Center : nouvelle page Écrans pour Niri et Umbriel (résolution, fréquence, échelle, rotation, position, VRR, et HDR sur Umbriel). Un réglage s'essaie 15 secondes, puis revient tout seul sans réponse.
- Pendant l'installation, Windows s'ajoute au menu de démarrage.

## 31 décembre 2026
- Première version.
