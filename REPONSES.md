# TP 8 – Stratégies GitHub Actions : réponses

Workflow : [`.github/workflows/tp-strategies.yml`](.github/workflows/tp-strategies.yml),
branche `feature/tp-strategies`, déclenché manuellement (`workflow_dispatch`).

> Remarque : le squelette installait seulement `requirements-dev.txt`, qui ne contient pas
> `fastapi`. L'étape `Install dependencies` installe donc aussi `requirements.txt`
> (`pip install -r requirements.txt -r requirements-dev.txt`), sinon les tests échouent à l'import.
>
> Le fichier du workflow a aussi été ajouté sur `main` : GitHub n'affiche le bouton
> *Run workflow* que si le workflow existe sur la branche par défaut. Chaque exécution a
> ensuite été lancée en choisissant la branche `feature/tp-strategies`.

## Partie 1 – La matrice de base

**Q1. Combien de jobs sont générés ? Donnez la liste des combinaisons.**

**6 jobs** : produit cartésien de 2 OS × 3 versions de Python.

| # | os | python-version |
|---|----|----------------|
| 1 | ubuntu-latest | 3.11 |
| 2 | ubuntu-latest | 3.12 |
| 3 | ubuntu-latest | 3.13 |
| 4 | windows-latest | 3.11 |
| 5 | windows-latest | 3.12 |
| 6 | windows-latest | 3.13 |

Les 6 jobs ont réussi
([exécution n°1](https://github.com/Hiba-20/python-fastapi-app/actions/runs/46076419084)).

## Partie 2 – `exclude` et `include`

**Q2. Combien de jobs au total ?**

**6 jobs** : 6 combinaisons de départ − 1 exclue (`windows-latest` + `3.11`) + 1 ajoutée
(`ubuntu-latest` + `3.14`, `experimental: true`) = **6**.

- Ubuntu : 3.11, 3.12, 3.13, 3.14 (expérimental)
- Windows : 3.12, 3.13

Résultat ([exécution n°2](https://github.com/Hiba-20/python-fastapi-app/actions/runs/46076593866)) :
6 jobs, Windows/3.11 n'apparaît plus et Ubuntu/3.14 est présent. Grâce à
`continue-on-error: ${{ matrix.experimental == true }}`, un échec du job 3.14 ne ferait pas
échouer le workflow (ici il a d'ailleurs réussi).

**Q3. Que se passerait-il si vous tentiez d'exclure la combinaison 3.14 ? Pourquoi ?**

Cela **n'aurait aucun effet** : le job 3.14 serait quand même créé. GitHub construit d'abord
la matrice à partir des listes `os` × `python-version`, applique ensuite `exclude`, et
seulement après ajoute les entrées `include`. Au moment où `exclude` s'applique, la
combinaison `ubuntu-latest` + `3.14` n'existe pas encore (3.14 ne figure pas dans la liste
`python-version`) : il n'y a rien à supprimer. `include` l'ajoute ensuite. Pour ne plus avoir
ce job, il faut retirer l'entrée de `include`.

## Partie 3 – `fail-fast`

Test volontairement cassé sur Windows (`tests/test_break.py`, supprimé ensuite).

| | `fail-fast: true` ([exécution n°3](https://github.com/Hiba-20/python-fastapi-app/actions/runs/46076821171)) | `fail-fast: false` ([exécution n°5](https://github.com/Hiba-20/python-fastapi-app/actions/runs/46077228127)) |
|---|---|---|
| Réussis | 4 (Ubuntu 3.11, 3.12, 3.13, 3.14) | 4 (Ubuntu 3.11, 3.12, 3.13, 3.14) |
| Échoués | 1 (Windows 3.13) | 2 (Windows 3.12, Windows 3.13) |
| Annulés | 1 (Windows 3.12) | 0 |

**Q4. Quelle est la différence observée ? Dans quel cas choisiriez-vous `true` ? `false` ?**

- Avec `fail-fast: true`, dès que Windows/3.13 a échoué, GitHub a **annulé** les jobs de la
  matrice encore en cours (Windows/3.12). Les jobs Ubuntu étaient déjà terminés, ils n'ont
  pas été touchés. On ne sait donc pas si Windows/3.12 échoue lui aussi.
- Avec `fail-fast: false`, **tous les jobs vont jusqu'au bout** : on voit que les deux jobs
  Windows échouent, donc que le problème est lié à Windows et pas à une version de Python.

Choix :
- **`true`** : pour un retour rapide et économiser des minutes de runner, par exemple sur
  une pull request où un seul échec suffit à bloquer la fusion.
- **`false`** : quand on veut le diagnostic complet (savoir *quelles* combinaisons cassent),
  par exemple pour une matrice de compatibilité, un build de release ou des tests nocturnes.

## Partie 4 – `max-parallel`

Avec `max-parallel: 2`, seuls 2 jobs de la matrice tournent en même temps. Les 4 autres
restent en attente (*Queued*) et démarrent au fur et à mesure que les précédents se
terminent : le workflow dure plus longtemps mais consomme au plus 2 runners à la fois.

Observé dans l'[exécution n°6](https://github.com/Hiba-20/python-fastapi-app/actions/runs/46077843343)
(6 jobs réussis, horaires UTC) :

| Job | Début | Fin |
|-----|-------|-----|
| ubuntu / 3.12 | 22:38:16 | 22:38:32 |
| ubuntu / 3.11 | 22:38:16 | 22:38:38 |
| ubuntu / 3.13 | 22:38:34 | 22:38:54 |
| windows / 3.12 | 22:38:39 | 22:39:17 |
| windows / 3.13 | 22:38:55 | 22:39:34 |
| ubuntu / 3.14 | 22:39:18 | 22:39:34 |

Chaque nouveau job démarre juste après la fin d'un autre : il n'y a jamais plus de 2 jobs
en cours. Sans `max-parallel`, les 6 jobs démarraient à la même seconde (exécutions n°1 à 5).

**Q5. Donnez deux raisons d'utiliser `max-parallel` en entreprise.**

1. **Maîtriser les ressources et les coûts** : le nombre de runners (surtout auto-hébergés)
   et les minutes de GitHub Actions sont limités. Limiter le parallélisme évite qu'une
   seule matrice monopolise tous les runners et bloque les pipelines des autres équipes.
2. **Protéger des ressources partagées** : quand les tests utilisent une base de données de
   test, un environnement de staging ou une API externe avec limite de débit (*rate limit*)
   ou nombre de licences limité, trop de jobs simultanés provoquent des conflits, des
   erreurs 429 ou des tests instables.
