# TechieFlow — Release Guide

| | |
|---|---|
| Purpose | How the owner publishes a new version of the npm package. |
| Audience | The framework owner. |
| Package | [`@techierathore/techieflow`](https://www.npmjs.com/package/@techierathore/techieflow) |
| Release workflow | [`.github/workflows/release.yml`](../.github/workflows/release.yml) |
| Check workflow | [`.github/workflows/validate.yml`](../.github/workflows/validate.yml) |
| Package manifest | [`package.json`](../package.json) |

After the one-time setup, nobody runs `npm publish` by hand and nobody creates a token. Publishing a GitHub release starts a workflow that confirms the commit's build is green, runs the checks and publishes through npm Trusted Publishing. The release tag is the version.

**Why no token.** npm Trusted Publishing lets GitHub prove to npm which repository and which workflow file is running. npm then hands the run a credential that dies when the run ends. There is nothing to copy, store, rotate or leak. npm is retiring the old long-lived publishing tokens, so this is the only route to set up now. It is the same route the Playbook already uses.

---

## 0. One-time setup

Do this once. It has three parts: publish the first version from your own computer, then tell npm to trust this repository's workflow, then never publish by hand again.

The package has to exist on npm before its Trusted Publisher settings page appears. That is why the first version is published from your machine.

### 0.1 Check the account

Sign in at <https://www.npmjs.com> and confirm the profile is `techierathore`. That account already owns the `@techierathore` scope through the Playbook package.

Two-factor authentication must be on. If it is not, open **Account settings**, then **Two-Factor Authentication**, and follow the steps. Keep the recovery codes in your password manager. Never paste a password, code or token into a chat, a document or a screenshot.

### 0.2 Prepare the machine

You need Node 22.14.0 or newer and npm 11.5.1 or newer. Check:

```bash
node --version
```

```bash
npm --version
```

If npm is older, update it:

```bash
npm install --global npm@11
```

### 0.3 Publish the first version from your computer

The workflow file `release.yml` must already be on GitHub before step 0.4, so push the branch first if you have not.

Step 1. Open a terminal in the TechieFlow folder and sign in. A browser window opens and asks for your password and the two-factor code.

```bash
npm login
```

Step 2. Set the first version on your machine only. Do not commit this change; the next step puts the file back.

```bash
npm version 1.0.0 --no-git-tag-version
```

Step 3. Publish. npm runs the checks first (validate and the installer test), then asks for a two-factor code.

```bash
npm publish --access public
```

Step 4. Put `package.json` back to its placeholder version so nothing version-related is ever committed.

```bash
git checkout -- package.json
```

Step 5. Open <https://www.npmjs.com/package/@techierathore/techieflow> and confirm version 1.0.0 is there.

### 0.4 Tell npm to trust the GitHub workflow

Step 1. On the package page, select **Settings**.

Step 2. Under **Trusted publishing**, select **GitHub Actions**.

Step 3. Enter these values exactly.

| npm field | Value |
|---|---|
| Organization or user | `techierathore` |
| Repository | `TechieFlow` |
| Workflow filename | `release.yml` |
| Environment name | leave blank |
| Allowed actions | `npm publish` |

Enter only `release.yml`, not `.github/workflows/release.yml`. Leave the environment blank so a release publishes without a manual approval click.

Step 4. Save.

From now on, every version is published by the workflow. Do not create an npm access token and do not add a secret to the repository. The workflow needs neither.

---

## 1. Choose the new version

npm versions cannot be replaced. Once `1.0.0` is published it is published forever. Choose the next number by the size of the change.

| Change | Example tag |
|---|---|
| Fix, nothing new | `v1.0.1` |
| New task, template or flag, nothing removed | `v1.1.0` |
| Something removed or renamed that a project depends on | `v2.0.0` |
| Try-out build for testing | `v1.1.0-beta.1`. Published under the npm tag `next`, so `@latest` does not pick it up. |

The first version, `1.0.0`, was published by hand in section 0. Releases start at `v1.0.1`.

---

## 2. Do not edit the version in package.json

`package.json` says `0.0.0-development` and stays that way. The workflow checks out the release tag and writes the tag's number into `package.json` on the build machine only. Nothing is committed. There is no version commit to make and nothing to keep in step by hand.

---

## 3. Commit and push

Commit the changes on a branch, push it and open a pull request. The **Validate** workflow runs on it; merge when it is green. After the merge it runs once more, on `main`: that is the run a release needs. The release refuses a commit whose Validate run is red, was stopped or never ran, and waits for one that is still going.

### Only a green build reaches main

GitHub lets anything into `main` until a rule says otherwise. Set it once, in the repository on github.com:

1. **Settings**, then **Rules**, then **Rulesets**, then **New ruleset**, then **New branch ruleset**.
2. Name it `main is green`. Set **Enforcement status** to **Active**. Leave the bypass list empty.
3. Under **Target branches**, choose **Add target**, then **Include default branch**.
4. Tick **Require a pull request before merging**, with 0 required approvals.
5. Tick **Require status checks to pass**, choose **Add checks**, type `build` and pick it. GitHub offers the name only after the workflow has run once with a job of that name.
6. Keep **Block force pushes** ticked. Choose **Create**.

The one check to require is `build`: it is green only when Linux and the stock Mac are green in both time zones and the browser cases are green.


`npm run validate` and `npm run test:install`, which the release runs too, check this:

| Check | What it proves |
|---|---|
| Mirror parity | Every file under `.claude/commands/TechieFlow/` equals its twin under `.tfcore/`. |
| OpenCode references | Every `{file:...}` in `opencode.jsonc` points at a file that exists. |
| Shell syntax | `bash -n` passes on every `.sh` file. |
| Shell portability | `tests/portability/run.sh`: no script uses a GNU-only tool option or a bash-4-only feature outside the shim library `.tfcore/utils/tf-portable.sh`, and the shim's own tests pass. Part of `npm run validate`. |
| Package contents | `npm pack --dry-run` works, ships every file the shell scripts deploy, and ships no local-only file. |
| Installer test | The installer and the three shell scripts produce identical folders, for brownfield, greenfield and update. |

The Validate workflow does more than the release does. It runs `bash tests/run-all.sh`, one time zone per job, on Linux and on a stock Mac (Apple's bash 3.2 at `/bin/bash` and the BSD tools, with Homebrew taken off the path): `npm run validate`, `npm run test:install` and every `tests/*/run.sh` in Asia/Kolkata, and in UTC all but those that read no clock, so a script that mixes local and UTC time fails. A fifth job runs the cases that open a browser. The last job, `build`, is green only when all five are.

Run these two before a release, and after every fix as well (owner, 2026-11-11: main went red on 10 Nov because a fix skipped them). One checks the shell scripts against a stock Mac, the other compares the two install routes.

```bash
npm run validate
```

```bash
npm run test:install
```

Then measure the release on every project before it is published or deployed. This command reads each project's documents, spec files and saved verify records, writes nothing, and prints one table: the rows whose verdict would move, the tests a phase verify would stop running, and the findings that would appear or go. It cannot run the screen and mockup checks, which need the running app: when one of those scripts changed, a row with a screen reads "not measured", never 0, and the cell says how many of the project's rows the last verify covered. Read the table before you go on. Give it the last release tag:

```bash
python3 scripts/measure-projects.py --base v1.3.0
```

Then run the framework against a real app (owner, 2026-12-07). This copies TrStudio into this repository's run folder, puts the new framework into the copy, runs the whole verify there and compares the result with TrStudio's Verified rows. It writes nothing into TrStudio. It took 58 min 51 s for all four phases on the Mac mini. A Verified row the new checker fails or cannot reach stops the release: `update-framework.sh` refuses to put the framework into a project until a clean check of this exact framework is on record.

```bash
bash scripts/tf-real-app-check.sh
```

To run the whole build, both time zones and the browser cases included (about 10 minutes on the Mac mini):

```bash
bash tests/run-all.sh
```

After a fix, run the failing case by its name first, for example `bash tests/faults/run.sh limit_29`. Then run the build once, at the end. Its last line says THE BUILD IS GREEN or THE BUILD IS RED; GitHub runs the same command.

---

## 4. Publish the GitHub release

Step 1. Open <https://github.com/techierathore/TechieFlow/releases>.

Step 2. Select **Draft a new release**.

Step 3. Under **Choose a tag**, type the new tag, for example `v1.0.1`, and select **Create new tag on publish**.

Step 4. Target `main`. A release always runs the workflow file of the commit it is made from, so a tag on a commit from before 29 December 2026 runs the older workflow, which does not ask whether the build is green.

Step 5. Give the release a title and a few lines saying what changed.

Step 6. Select **Publish release**.

Publishing the release starts the **Publish npm package** workflow. Pushing a tag by itself does not. You need not wait for Validate on `main` to finish first: the workflow waits for it, up to 75 minutes.

---

## 5. What the workflow does

1. Finds the commit the tag points at and asks GitHub how the Validate workflow ended on exactly that commit (`scripts/require-green-build.mjs`). Green: it goes on. Still running: it waits. Red, stopped or never run: the run stops here and nothing is published. When a commit has more than one run, the newest decides. A pull request's own run does not count, because it tests the merge and not that commit.
2. Checks out that commit, and installs Node 22.14.0 and npm 11.
3. Reads the version from the tag. A tag that does not start with `v` fails the run.
4. Writes that version into `package.json` on the build machine.
5. Refuses to continue if that version is already on npm.
6. Runs the checks: validate, the installer test, and a dry-run pack. Any failure stops the run here.
7. On another machine, asks once more whether that commit's build is green, because GitHub can retry this step alone at a later time. Then it checks out the same commit and runs `npm publish`. npm runs the checks once more, then publishes through Trusted Publishing with provenance, which ties the published files to this exact commit and run. A stable version goes to the npm tag `latest`. A pre-release goes to `next`.
8. Asks npm for the new version and fails if it is not listed within ten minutes. npm can take a few minutes to list a version it has already accepted; v1.1.0 took three.

---

## 6. Confirm

Step 1. Open the repository's **Actions** tab and select the **Publish npm package** run. Wait for the green tick.

Step 2. Open <https://www.npmjs.com/package/@techierathore/techieflow> and check the version number. The **Provenance** box on that page shows the workflow run that built it.

Step 3. Try it in an empty folder.

```bash
mkdir tf-check && cd tf-check && git init
```

```bash
npx @techierathore/techieflow@latest install --greenfield
```

```bash
ls -a
```

You should see `.tfcore`, `.claude`, `.opencode`, `opencode.jsonc`, `docs`, `src`, `tests` and no `node_modules`.

---

## 7. If something goes wrong

| Problem | What to do |
|---|---|
| Validate is red on `main` | Open the run, read the failing check, fix it, push again. Do not release until it is green. |
| The release says `NOT PUBLISHED: the build … ended "failure"` | Nothing went to npm. Fix the fault, merge the fix, and publish it as the next version. |
| The release says the build ended "cancelled" or never ran | Nothing went to npm. Open **Actions**, select **Validate**, select **Run workflow** and pick the tag. When it is green, select **Publish npm package**, **Run workflow**, and enter the same tag. |
| The run says the version already exists | Create the next version. A published version cannot be replaced. |
| The run says the tag must start with `v` | Delete the release and the tag, and create them again with a tag like `v1.0.1`. |
| The workflow did not start | You pushed a tag without publishing a release. Open the Releases page and publish one for that tag. |
| `ENEEDAUTH` or `E404` on publish | The Trusted Publisher entry on npm does not match. Check all five values in section 0.4, especially that the workflow filename is exactly `release.yml`, and that the publish job has `id-token: write`. Do not add a token. |
| `E403` mentioning two-factor authentication | Only happens on a manual publish. Complete the two-factor prompt. The workflow never sees this. |
| The first manual publish returns `402` | The command is missing `--access public`. |
| The publish failed after the release was created and the cause is now fixed | Open **Actions**, select **Publish npm package**, select **Run workflow**, enter the existing tag. The run confirms that the tag's build is green and publishes it. |
| npm still shows the old version | Wait for the run to finish, then reload the page. |
