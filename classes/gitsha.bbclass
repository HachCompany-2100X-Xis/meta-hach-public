#
# gitsha.bbclass: Logs the git SHA and branch of the current source for recipes inheriting this class.
#
# Hach Company 2025
#

# Add a task which logs the git commit hash and branch of the project's source code.
addtask do_fetchlog after do_unpack before do_patch
python do_fetchlog() {
    proj = d.getVar('PN') or "unknown"
    source_dir = d.getVar('S')

    # Determine git commit hash and branch
    commit_hash = None
    branch_name = None
    try:
        import subprocess

        # Get the commit SHA
        result_sha = subprocess.run(["git", "-C", source_dir, "rev-parse", "HEAD"], capture_output=True, text=True)
        commit_hash = result_sha.stdout.strip()

        # Get the branch name (or "HEAD" if detached)
        result_branch = subprocess.run(["git", "-C", source_dir, "rev-parse", "--abbrev-ref", "HEAD"], capture_output=True, text=True)
        branch_name = result_branch.stdout.strip()

        # Log the project's git hash and branch to console
        bb.plain("GIT_INFO[%s] = %s:%s" % (proj, branch_name, commit_hash))
    except Exception as e:
        bb.warn("Unable to determine git commit SHA or branch for %s: %s" % (proj, str(e)))

    # Log the git branch and SHA to a temporary file in the format <branchName>:<Git SHA>
    if commit_hash is not None and branch_name is not None:
        try:
            # Write the branch and SHA to a temp file
            git_info_file = os.path.join(d.getVar('WORKDIR'), 'GIT_INFO')
            with open(git_info_file, 'w') as f:
                f.write("%s:%s\n" % (branch_name, commit_hash))
        except Exception as e:
            bb.warn("Unable to write git branch and SHA for %s: %s" % (proj, str(e)))
}

do_install:append() {
    install -d ${D}${sysconfdir}/gitsha
    if [ -f ${WORKDIR}/GIT_INFO ]; then
        install -m 644 ${WORKDIR}/GIT_INFO ${D}${sysconfdir}/gitsha/${PN}
    else
        bbwarn "GIT_INFO file not found for ${PN}"
    fi
}

# Save the git branch and SHA on the file system in /etc/gitsha/<recipe_name>
FILES:${PN} += "\
    ${sysconfdir}/gitsha/${PN} \
"

