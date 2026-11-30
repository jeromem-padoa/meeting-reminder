<h1><img src="Resources/AppIcon.png" alt="" width="64" align="absmiddle"> MeetingReminder</h1>

Petite app de barre des menus pour macOS 14+ : 2 minutes avant chaque réunion, un bandeau flottant apparaît en haut de l'écran avec un bouton **Rejoindre**.

<p align="center"><img src="docs/banner.svg" alt="Bandeau affiché 2 minutes avant une réunion, avec le bouton Rejoindre" width="532"></p>

L'agenda est lu via le Calendrier de macOS (EventKit). Votre compte Google doit donc être ajouté dans *Réglages Système → Comptes Internet*. Aucun OAuth n'est nécessaire.

## Installation

```bash
make install   # build + installe dans ~/Applications et lance l'app
```

Autres cibles : `make` (build seul), `make dmg` (image disque), `make help` (liste complète).

Au premier lancement :
1. macOS demande l'accès à l'agenda : cliquez sur **Autoriser l'accès complet**.
2. L'app s'ajoute automatiquement au lancement à l'ouverture de session. Vous pouvez désactiver cette option dans le menu.

## Fonctionnement

- **Bandeau** : affiché 2 min avant le début, sur l'écran où se trouve la souris, au-dessus des apps en plein écran. Il disparaît au clic sur « Rejoindre », sur la croix ✕, ou tout seul 5 min après le début. Quand plusieurs réunions se chevauchent, les bandeaux s'empilent.
- **Chevron ⌄** : Rappeler dans 1 min, Ouvrir dans le Calendrier, Copier le lien, Ignorer.
- **Liens reconnus** : Google Meet, Zoom, Teams et Slack Huddle. Le lien est cherché dans le champ URL, puis le lieu, puis la description de l'événement. Il s'ouvre toujours dans le navigateur par défaut.
- **Événements ignorés** : les événements refusés, annulés ou « toute la journée », et ceux des agendas décochés.
- **Barre des menus** : compte à rebours jusqu'à la prochaine réunion du jour, liste des réunions du jour, choix des agendas, lancement au démarrage.

## Dépannage

- **Pas de bandeau** : vérifiez dans le menu que l'agenda est coché et que l'événement apparaît bien dans l'app Calendrier. La synchro Google de macOS peut prendre quelques minutes.
- **L'accès à l'agenda est redemandé après chaque recompilation** : c'est normal avec une signature ad hoc. Pour réinitialiser l'autorisation :
  ```bash
  tccutil reset Calendar local.perso.MeetingReminder
  ```
- **Logs** : `log stream --predicate 'process == "MeetingReminder"'`
