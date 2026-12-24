[English](README.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [हिन्दी](README.hi.md) · [Español](README.es.md) · [العربية](README.ar.md) · [Français](README.fr.md)

# Spacer — Gardez le Mac éveillé pendant le travail · Disque, CPU et mémoire

**[Télécharger le DMG prêt à lancer](https://github.com/cnc-club/MacOS-Spacer/releases/download/v0.4.0/Spacer-0.4.0-macOS-arm64.dmg)** · Apple Silicon · macOS 14+

**Fonction principale : le Mac reste éveillé pendant les sessions Codex locales actives. À la fin de la dernière tâche, les demandes empêchant la veille sont libérées.** Les tâches planifiées, discussions inactives et travaux terminés ou interrompus ne comptent pas. Gratuit et open source, sans publicité, abonnement ni compte.

Spacer réunit l’analyseur de disque MacOS-Spacer, le moniteur de processus Pulse et le moteur de veille de RedEyes dans une app native SwiftUI. Interface en anglais, russe, chinois simplifié, hindi, espagnol, arabe et français ; l’arabe s’affiche de droite à gauche.

## Rester éveillé pour les sessions actives

Ouvrez **Rester éveillé** et activez l’option pour les sessions actives. Elle fonctionne depuis tous les onglets et est désactivée par défaut. Le lancement à la connexion est facultatif.

Pour fermer le couvercle du MacBook, copiez l’app dans Applications, configurez le service facultatif et autorisez la demande d’administrateur macOS. Attendez **Prêt — vous pouvez fermer le couvercle**. Sans le service, seule la veille d’inactivité peut être empêchée. Désactiver la fonction, fermer la dernière fenêtre ou quitter Spacer libère ses demandes ; d’autres apps peuvent encore empêcher la veille.

Gardez le Mac ventilé et hors d’un sac pendant le travail. La veille est autorisée en cas de chaleur critique ou de batterie à 10% ou moins sans alimentation. Le service restaure son changement après déconnexion du client ou expiration de son bail court. Supprimez le service depuis l’app avant de la désinstaller. Une mise à jour peut nécessiter une nouvelle configuration.

![Rester éveillé, avec données d’exemple](docs/screenshots/stay-awake-fr.png)

## Disque et processus

- Espace libre et tailles des dossiers accessibles, y compris hors du dossier personnel.
- Arborescence depuis la racine, chemin cliquable et graphique circulaire à deux niveaux.
- Recherche par nom ou chemin, tri par taille et suggestions de nettoyage expliquées. La corbeille exige une confirmation.
- Applications regroupées ou processus individuels, tri par CPU ou mémoire RSS, recherche par nom, PID ou chemin.
- Fonction des services connus et conseils de fermeture. Seule une fermeture normale est demandée après confirmation ; aucun arrêt forcé ou automatique des services système.

Les valeurs CPU proviennent des mesures ou moyennes de macOS `ps` ; 100% correspond à un cœur logique. RSS n’est ni l’empreinte ni la pression mémoire du Moniteur d’activité. La mémoire partagée peut être comptée plusieurs fois et les assistants externes au paquet de l’app peuvent être omis. Les tailles disque sont logiques : APFS, compression et fichiers cloud influencent l’espace récupéré. Les suggestions reposent sur l’emplacement et l’ancienneté, sans prouver qu’un fichier est inutile. Pas de détection de doublons ni de garantie d’accélération. Seuls les fichiers autorisés du dossier personnel peuvent être placés dans la corbeille, qui n’est jamais vidée par Spacer.

## Télécharger et lancer

Ouvrez **Spacer-0.4.0-macOS-arm64.dmg**, puis lancez Spacer.app directement ou copiez-la dans Applications. Swift, Xcode et Terminal ne sont pas nécessaires. [Versions GitHub](https://github.com/cnc-club/MacOS-Spacer/releases). Nécessite **Apple Silicon (M1 ou ultérieur) et macOS 14+**. L’app est signée localement, sans notarisation Apple ; macOS peut demander votre autorisation pour l’ouvrir.

Les dossiers protégés peuvent nécessiter l’accès complet au disque dans Réglages Système → Confidentialité et sécurité. Le moniteur de processus ne nécessite pas d’administrateur ; l’installation du service facultatif de couvercle le nécessite.

## Confidentialité et limites

Seuls les métadonnées d’état et verrous de travail des bases Codex locales sont lus, sans titres, messages ni envoi de données. Le format interne peut changer : si l’état est indisponible, l’app le signale et libère la veille après six secondes de grâce. Elle ne détecte pas les commandes Terminal arbitraires, tâches distantes ou autres apps d’IA.

[Compiler et tester](README.md#build-from-source) · [Guide de traduction](docs/LOCALIZATION.md). Projet principal sous [MIT](LICENSE), composants de RedEyes sous [0BSD](Sources/Spacer/Resources/Notices/RedEyes-0BSD.txt). Copyright © 2026 Nick. Sans affiliation avec Apple.
