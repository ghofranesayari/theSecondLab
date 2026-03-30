# Guide CI/CD - GitHub Actions

## 1. Objectif
Ce projet utilise deux workflows GitHub Actions:

- `ci.yml`: verification sur runner GitHub a chaque `push` et `pull_request`
- `cd-demo.yml`: synchronisation automatique de `main` vers `streamlit-demo` apres un commit `main` valide par la CI

## 2. Ce que fait la CI
Le workflow `CI` execute, dans cet ordre:

1. installation Python 3.12
2. installation des dependances depuis `requirements.lock`
3. `python scripts/preflight.py --quick`
4. `./scripts/test_d1.ps1 -Coverage -MinCoverage 20`
5. `python scripts/eval_d3.py --enforce-gate --min-micro-f1 0.65`

Points utiles:

- `requirements.lock` est compatible Linux, y compris pour `pywin32` qui reste limite a Windows
- `scripts/test_d1.ps1` isole maintenant ses fichiers temporaires et ses fichiers de couverture pour eviter les collisions entre executions locales et CI

## 3. Initialiser le depot Git et pousser sur GitHub
Depuis la racine du projet:

```powershell
git init -b main
git add .
git commit -m "chore: add github actions ci cd"
git remote add origin https://github.com/<owner>/<repo>.git
git push -u origin main
```

Ensuite, GitHub Actions lance automatiquement la CI sur `main`.

## 4. Activer le CD demo
Le workflow `CD Demo` s'appuie sur le `GITHUB_TOKEN` du depot pour pousser sur `streamlit-demo`.

Verifier dans GitHub:

1. `Settings > Actions > General`
2. `Workflow permissions`
3. activer `Read and write permissions`

Une fois ce droit disponible:

- chaque `push` reussi sur `main` met a jour `streamlit-demo`
- la branche `streamlit-demo` peut servir de branche de demo Streamlit ou de branche suivie par un service de deploiement

## 5. Commandes locales recommandees
Avant de pousser:

```powershell
python scripts\preflight.py --quick
.\scripts\test_d1.ps1 -Coverage -MinCoverage 20
python scripts\eval_d3.py --enforce-gate --min-micro-f1 0.65
```

Si vous utilisez le venv local:

```powershell
.\scripts\install_env.ps1
```

## 6. Depannage rapide
### CI ne demarre pas
- verifier que les fichiers sont bien dans `.github/workflows/`
- verifier que la branche par defaut du depot est `main`

### CD demo ne pousse pas
- verifier les permissions `Read and write` pour GitHub Actions
- verifier que le workflow `CI` s'appelle bien `CI` (c'est le nom ecoute par `cd-demo.yml`)

### Installation lockfile en erreur sous Linux
- verifier que `requirements.lock` contient bien `pywin32==311 ; sys_platform == "win32"`
