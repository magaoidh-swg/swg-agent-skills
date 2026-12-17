# Images in issue comments: the `evidence` branch

**The problem.** GitHub has no API to upload an image into an issue comment. The web editor's
drag-and-drop upload goes to an endpoint that is not part of the public API, so an agent with
`gh` cannot attach a picture the way a person does.

**The method.** Commit the images to the **same repository**, on an orphan branch `evidence`
that shares no history with the code and is never merged, one folder per issue or pull request
number. Then link them from the comment. `publish-evidence.ps1` does it through the contents
API as the signed-in `gh` account; nothing is cloned or checked out.

- The branch is created on first use: a tree with one README, a commit with no parent, a ref.
- Each image is one commit (`PUT repos/<repo>/contents/<n>/<file>`). A file of the same name is
  refused unless `-Force`.
- Images: png, jpg, gif, webp, under 20 MB each (keep them far smaller: a 1280-wide JPEG at
  quality 84 is about 200 KB).

**The links.**

| Repository | Markdown | Who sees the image |
|---|---|---|
| Public | `![a](https://raw.githubusercontent.com/<repo>/evidence/<n>/<file>)` | Anyone |
| Private | `![a](https://github.com/<repo>/blob/evidence/<n>/<file>?raw=true)` and a blob link | People who can read the repository |

A raw URL of a private repository needs a token, so it would not render in the comment; the
`blob/...?raw=true` form renders for signed-in readers.

**Keep it tidy.** The branch only grows; that is the point (the evidence stays with the issue).
Do not merge it, do not branch from it, and keep the default branch protected as usual. If a
picture must go (it showed something it should not), deleting the file does not remove it from
the branch's history: rewriting that history and asking GitHub support to purge cached views is
the only way, which is why the privacy check comes first.

**Other forges.** GitLab has a project uploads API (`POST /projects/:id/uploads`) that returns
Markdown for a comment, so the branch is not needed there. Elsewhere, the same branch method
works with any forge that serves raw files from a branch.
