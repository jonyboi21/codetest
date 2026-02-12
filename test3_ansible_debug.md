# DevOps Engineer — Code Test 3: Ansible Playbook Debugging

## Fix the Broken Ansible Playbook

**Estimated Time:** 30 minutes
**Difficulty:** Entry-Level

---

## Scenario

A colleague wrote an Ansible playbook to configure a fresh **Ubuntu 22.04 LTS** server as a basic Nginx web server. The playbook should:

1. Install Nginx
2. Deploy a custom `index.html` from a template
3. Deploy a custom Nginx site configuration
4. Ensure Nginx is running and enabled at boot
5. Create a dedicated `webadmin` user

The playbook uses Ubuntu/Debian-specific modules (e.g., `apt` instead of `yum`/`dnf`) and Ubuntu file paths (e.g., `/etc/nginx/sites-available/`, which does not exist on RHEL-based distros).

The playbook has **6 bugs** that will cause it to fail. Find and fix all of them. For each bug, add a YAML comment (`# FIX: ...`) explaining what was wrong.

---

## The Broken Playbook

Save the corrected version as `webserver.yml`.

```yaml
---
- name: Configure Nginx Web Server
  hosts: webservers
  become: yes
  vars:
    http_port: 8080
    server_name: "{{ inventory_hostname }}"
    doc_root: /var/www/mysite

  tasks:
    - name: Update apt cache
      apt:
        update_cache: yes
        cache_valid_time: 3600

    - name: Install Nginx
      apt:
        name: nginx
        state: installed

    - name: Create document root
      file:
        path: "{{ doc_root }}"
        state: directory
        owner: www-data
        group: www-data
        mode: "0755"

    - name: Deploy custom index.html
      template:
        src: templates/index.html.j2
        dest: "{{ doc_root }}/index.html"
        owner: www-data
        group: www-data
      notify: Restart nginx

    - name: Deploy Nginx site config
      template:
        src: templates/mysite.conf.j2
        dest: /etc/nginx/sites-available/mysite.conf
        owner: root
        group: root
        mode: "0644"
      notify: Restart nginx

    - name: Enable site config
      file:
        src: /etc/nginx/sites-available/mysite.conf
        dest: /etc/nginx/sites-enabled/mysite.conf
        state: link
      notify: Restart nginx

    - name: Remove default site
      file:
        path: /etc/nginx/sites-enabled/default
        state: absent
      notify: Restart nginx

    - name: Ensure Nginx is started and enabled
      service:
        name: nginx
        state: started
        enabled: yes

    - name: Create webadmin user
      user:
        name: webadmin
        groups: www-data
        append: yes
        shell: /bin/bash
        create_home: true
        password: {{ 'changeme123' | password_hash('sha512') }}

  handlers:
    - name: Restart Nginx
      service:
        name: nginx
        state: restarted
```

---

## Supporting Files

You do **not** need to create these template files, but here is what they would contain for context:

**`templates/index.html.j2`**
```html
<html>
<body>
  <h1>Welcome to {{ server_name }}</h1>
  <p>Listening on port {{ http_port }}</p>
</body>
</html>
```

**`templates/mysite.conf.j2`**
```nginx
server {
    listen {{ http_port }};
    server_name {{ server_name }};
    root {{ doc_root }};
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }
}
```

---

## Hints

The 6 bugs fall into these categories:

1. **Invalid module parameter value** — A state value that works in `yum`/`dnf` (RHEL/CentOS) but is not valid for the `apt` module (Ubuntu/Debian).
2. **Handler name mismatch** — Ansible handlers are case-sensitive.
3. **Missing Jinja2 quoting** — A variable expression that will cause a YAML parse error.
4. **Incorrect module state value** — A state value that doesn't exist for the module being used.
5. **Task ordering problem** — A task is in the wrong position relative to another task it depends on.
6. **Missing privilege escalation on a task-level override scenario** — Think about what happens if a task needs different permissions. *(Read carefully — this one is subtle.)*

**Note on Bug #6:** Look at the playbook-level settings and consider whether every task has what it needs. Sometimes a bug is about something that _should_ be different at the task level, or a common real-world mistake where people set `become: yes` at the play level but then a task's behavior is still wrong for a different reason related to privilege or ownership.

_Re-read the hint for #6 carefully — it may involve a task doing the right thing with the wrong outcome because of how Ansible executes it, not a missing keyword._

---

## Evaluation Criteria

| Criteria | Weight |
|---|---|
| All 6 bugs correctly identified | 40% |
| All fixes are correct and the playbook would run | 35% |
| Clear `# FIX:` comments explaining each bug | 25% |

---

## Bonus (Optional)

- Add a `validate` parameter to the Nginx config deployment task to check syntax before applying.
- Add a task that opens port `{{ http_port }}` using UFW (Ubuntu's default firewall, via the `community.general.ufw` module).
- Add a `pre_tasks` section that verifies the target is running Ubuntu.

---

## Submission

Submit your corrected `webserver.yml` file with `# FIX:` comments inline for each change.

Good luck!
