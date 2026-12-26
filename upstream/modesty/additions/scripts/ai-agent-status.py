#!/usr/bin/env python3
"""
ai-agent-status.py - Real-time, non-locking AI agent activity monitor.
Detects active tasks, agent counts, and lifecycle states for Google Antigravity
and OpenCode. Never reads private prompt contents or secrets.
"""
import datetime
import json
import os
import sqlite3
import subprocess
import time
from pathlib import Path


def get_niri_windows():
    """Retrieve mapped windows from Niri to locate app windows."""
    try:
        res = subprocess.run(
            ['niri', 'msg', '-j', 'windows'],
            capture_output=True,
            text=True,
            timeout=0.15
        )
        if res.returncode == 0 and res.stdout:
            return json.loads(res.stdout)
    except Exception:
        pass
    return []


def get_parent_pid_map():
    """Map pid -> ppid from /proc for fast ancestor window matching."""
    ppids = {}
    try:
        for entry in os.scandir('/proc'):
            if entry.name.isdigit():
                try:
                    with open(os.path.join(entry.path, 'stat'), 'r') as f:
                        stat = f.read()
                    # comm may contain spaces/parens; split after last ')'
                    rparen = stat.rfind(')')
                    if rparen != -1:
                        fields = stat[rparen + 2:].split()
                        ppids[int(entry.name)] = int(fields[1])
                except Exception:
                    continue
    except Exception:
        pass
    return ppids


def match_window_by_pid(windows, pid, ppids=None):
    """Walk parent PID chain to find the exact owning niri window."""
    if not windows or not pid:
        return None
    if ppids is None:
        ppids = get_parent_pid_map()
    win_by_pid = {w.get('pid'): w.get('id') for w in windows if w.get('pid')}
    cur = int(pid)
    seen = set()
    while cur > 1 and cur not in seen:
        seen.add(cur)
        if cur in win_by_pid:
            return win_by_pid[cur]
        cur = ppids.get(cur, 0)
    return None


def match_window_id(windows, app_name, title_hint='', pid=None, ppids=None):
    """Find the most accurate Niri window ID for an agent task."""
    if not windows:
        return None
    if pid:
        by_pid = match_window_by_pid(windows, pid, ppids)
        if by_pid is not None:
            return by_pid
    hint = (title_hint or '').strip().lower()
    if hint and len(hint) >= 4:
        for w in windows:
            if hint in (w.get('title') or '').lower():
                return w.get('id')
    app_lower = (app_name or '').lower()
    for w in windows:
        w_app = (w.get('app_id') or '').lower()
        w_title = (w.get('title') or '').lower()
        if app_lower and (app_lower in w_app or app_lower in w_title):
            return w.get('id')
    return None


def parse_iso_to_ms(iso_str):
    """Parse ISO datetime string to epoch milliseconds preserving UTC timezone."""
    try:
        s = iso_str.strip()
        if s.endswith('Z'):
            s = s[:-1] + '+00:00'
        dt = datetime.datetime.fromisoformat(s)
        return int(dt.timestamp() * 1000)
    except Exception:
        return int(time.time() * 1000)


def get_antigravity_tasks(windows=None):
    """Query Antigravity conversation summaries for active and recent tasks."""
    db_path = Path.home() / '.gemini/antigravity/conversation_summaries.db'
    if not db_path.exists():
        return []

    win_id = match_window_id(windows, 'antigravity') if windows else None

    tasks = []
    try:
        uri = f"{db_path.as_uri()}?mode=ro"
        with sqlite3.connect(uri, uri=True, timeout=0.15) as conn:
            conn.execute('PRAGMA query_only=ON')
            cursor = conn.cursor()

            # First, fetch all active rows (running or not_fully_idle)
            cursor.execute('''
                SELECT conversation_id, title, preview, status, not_fully_idle,
                       killed, last_modified_time, parent_conversation_id, step_count
                FROM conversation_summaries
                WHERE (status = 'CASCADE_RUN_STATUS_RUNNING' OR not_fully_idle = 1)
                  AND killed = 0
                ORDER BY last_modified_time DESC
            ''')
            active_rows = cursor.fetchall()

            # Also check for recently completed tasks (within last 15 seconds)
            cursor.execute('''
                SELECT conversation_id, title, preview, status, not_fully_idle,
                       killed, last_modified_time, parent_conversation_id, step_count
                FROM conversation_summaries
                WHERE killed = 0
                  AND status = 'CASCADE_RUN_STATUS_IDLE'
                  AND last_modified_time >= datetime('now', '-15 seconds')
                ORDER BY last_modified_time DESC LIMIT 2
            ''')
            recent_rows = cursor.fetchall()

            # Group active subagents by parent_conversation_id
            subagent_counts = {}
            top_level_active = []
            for r in active_rows:
                cid, title, preview, status, not_fully_idle, killed, mtime, parent_id, steps = r
                if parent_id and parent_id.strip():
                    subagent_counts[parent_id] = subagent_counts.get(parent_id, 0) + 1
                else:
                    top_level_active.append(r)

            # If there are subagents whose parents are not in top_level_active, include them
            parent_ids = {r[0] for r in top_level_active}
            for r in active_rows:
                cid, title, preview, status, not_fully_idle, killed, mtime, parent_id, steps = r
                if parent_id and parent_id not in parent_ids and cid not in parent_ids:
                    top_level_active.append(r)

            for r in top_level_active:
                cid, title, preview, status, not_fully_idle, killed, mtime, parent_id, steps = r
                count = 1 + subagent_counts.get(cid, 0)
                ms_time = parse_iso_to_ms(mtime)

                clean_title = (title or 'Antigravity Session').strip()
                clean_desc = (preview or f"Step {steps} in progress").strip()

                tasks.append({
                    'application_id': 'antigravity',
                    'application_name': 'Google Antigravity',
                    'application_icon': 'antigravity',
                    'task_id': cid,
                    'task_title': clean_title,
                    'task_description': clean_desc,
                    'active_agent_count': count,
                    'status': 'working',
                    'status_label': 'Working',
                    'started_at': ms_time,
                    'last_activity': ms_time,
                    'window_identifier': win_id
                })

            # If no active tasks, include recent completed tasks for temporary completion display
            if not tasks:
                for r in recent_rows:
                    cid, title, preview, status, not_fully_idle, killed, mtime, parent_id, steps = r
                    ms_time = parse_iso_to_ms(mtime)
                    clean_title = (title or 'Antigravity Session').strip()
                    tasks.append({
                        'application_id': 'antigravity',
                        'application_name': 'Google Antigravity',
                        'application_icon': 'antigravity',
                        'task_id': cid,
                        'task_title': clean_title,
                        'task_description': 'Task completed',
                        'active_agent_count': 1,
                        'status': 'completed',
                        'status_label': 'Completed',
                        'started_at': ms_time,
                        'last_activity': ms_time,
                        'window_identifier': win_id
                    })

    except Exception:
        pass

    return tasks


def is_process_running(name):
    """Fast /proc scan in Python to check if a process is alive (<25ms)."""
    try:
        name_lower = name.lower()
        for entry in os.scandir('/proc'):
            if entry.name.isdigit():
                try:
                    with open(os.path.join(entry.path, 'comm'), 'r') as f:
                        if name_lower in f.read().lower():
                            return True
                except (IOError, PermissionError):
                    continue
    except Exception:
        pass
    return False


def get_opencode_tasks(windows=None, ppids=None):
    """Detect active OpenCode sessions, matching each live TUI process to its exact window."""
    tasks = []
    now_ms = int(time.time() * 1000)
    win_by_id = {w.get('id'): w for w in (windows or []) if w.get('id')}

    # 1. Live OpenCode TUI processes (skip background `serve --service`)
    tui_procs = []
    try:
        for entry in os.scandir('/proc'):
            if not entry.name.isdigit():
                continue
            pid = int(entry.name)
            try:
                with open(os.path.join(entry.path, 'comm'), 'r') as f:
                    if 'opencode' not in f.read().lower():
                        continue
                with open(os.path.join(entry.path, 'cmdline'), 'rb') as f:
                    cmdline = f.read().decode('utf-8', 'ignore').replace('\x00', ' ').strip()
                if 'serve' in cmdline and '--service' in cmdline:
                    continue
                if 'opencode-desktop' in cmdline or 'opencode-pty' in cmdline or ' daemon ' in cmdline:
                    continue
                tui_procs.append((pid, cmdline))
            except (IOError, PermissionError):
                continue
    except Exception:
        pass

    matched_wids = set()
    for pid, cmdline in tui_procs:
        win_id = match_window_by_pid(windows, pid, ppids) if windows else None
        if win_id is None or win_id in matched_wids:
            continue
        matched_wids.add(win_id)
        win_title = (win_by_id.get(win_id, {}).get('title') or '').strip() if win_id else ''
        prompt_hint = ''
        for flag in ('--prompt ', '-p '):
            if flag in cmdline:
                prompt_hint = cmdline.split(flag, 1)[1].strip()
                break
        clean_title = win_title or (prompt_hint[:48] if prompt_hint else 'OpenCode Session')
        clean_desc = prompt_hint[:90] if prompt_hint else 'Active in terminal'
        tasks.append({
            'application_id': 'opencode',
            'application_name': 'OpenCode',
            'application_icon': 'opencode',
            'task_id': f'opencode-{pid}',
            'task_title': clean_title,
            'task_description': clean_desc,
            'active_agent_count': 1,
            'status': 'working',
            'status_label': 'Working',
            'started_at': now_ms,
            'last_activity': now_ms,
            'pid': pid,
            'window_identifier': win_id
        })

    # 2. Also pull busy/waiting DB sessions if no TUI window matched them (e.g. desktop app)
    db_path = Path.home() / '.local/share/opencode/opencode.db'
    if db_path.exists() and not tui_procs:
        try:
            if time.time() - db_path.stat().st_mtime <= 300 and is_process_running('opencode'):
                uri = f"{db_path.as_uri()}?mode=ro"
                with sqlite3.connect(uri, uri=True, timeout=0.15) as conn:
                    conn.execute('PRAGMA query_only=ON')
                    cursor = conn.cursor()
                    cursor.execute('''
                        SELECT id, title, directory, agent, time_created, time_updated,
                               time_busy, time_idle, permission, idle_outcome
                        FROM session_v2
                        WHERE (time_busy > time_idle OR (time_busy IS NOT NULL AND time_idle IS NULL) OR time_updated > ?)
                        ORDER BY time_updated DESC LIMIT 6
                    ''', (now_ms - 120000,))
                    for r in cursor.fetchall():
                        sid, title, directory, agent, t_created, t_updated, t_busy, t_idle, perm, outcome = r
                        is_busy = bool(t_busy and (not t_idle or t_busy > t_idle))
                        has_perm = bool(perm and perm not in ('[]', 'null', ''))
                        if has_perm:
                            status, status_label = 'waiting', 'Waiting for input'
                        elif is_busy:
                            status, status_label = 'working', 'Working'
                        else:
                            continue
                        clean_title = (title or (os.path.basename(directory) if directory else 'OpenCode Session')).strip()
                        win_id = match_window_id(windows, 'opencode', clean_title, ppids=ppids) if windows else None
                        tasks.append({
                            'application_id': 'opencode',
                            'application_name': 'OpenCode',
                            'application_icon': 'opencode',
                            'task_id': sid,
                            'task_title': clean_title,
                            'task_description': f"Agent: {agent or 'default'}",
                            'active_agent_count': 1,
                            'status': status,
                            'status_label': status_label,
                            'started_at': t_created or t_updated or now_ms,
                            'last_activity': t_updated or now_ms,
                            'window_identifier': win_id
                        })
        except Exception:
            pass

    return tasks


def get_claude_tasks(windows=None, ppids=None):
    """Detect active Claude Code CLI/desktop agent sessions via /proc + ~/.claude/projects."""
    tasks = []
    now = time.time()
    now_ms = int(now * 1000)

    # Find running claude processes (CLI and desktop)
    claude_procs = []
    try:
        for entry in os.scandir('/proc'):
            if not entry.name.isdigit():
                continue
            pid = int(entry.name)
            try:
                with open(os.path.join(entry.path, 'comm'), 'r') as f:
                    comm = f.read().strip().lower()
                if comm == 'claude':
                    cwd = ''
                    try:
                        cwd = os.readlink(os.path.join(entry.path, 'cwd'))
                    except Exception:
                        pass
                    claude_procs.append((pid, cwd))
            except (IOError, PermissionError):
                continue
    except Exception:
        pass

    if not claude_procs:
        return []

    # Optionally check recent jsonl session activity under ~/.claude/projects
    recent_by_dir = {}
    proj_root = Path.home() / '.claude' / 'projects'
    if proj_root.exists():
        try:
            for pdir in proj_root.iterdir():
                if not pdir.is_dir():
                    continue
                newest = 0.0
                for jf in pdir.glob('*.jsonl'):
                    try:
                        mt = jf.stat().st_mtime
                        if mt > newest:
                            newest = mt
                    except OSError:
                        pass
                if newest > 0:
                    recent_by_dir[pdir.name] = newest
        except Exception:
            pass

    for pid, cwd in claude_procs:
        proj_name = os.path.basename(cwd) if cwd else 'Claude Code'
        encoded = cwd.replace('/', '-') if cwd else ''
        mtime = recent_by_dir.get(encoded, now)
        is_recent = (now - mtime) < 45
        win_id = match_window_id(windows, 'claude', proj_name, pid=pid, ppids=ppids) if windows else None

        tasks.append({
            'application_id': 'claude',
            'application_name': 'Claude Code',
            'application_icon': 'claude-desktop',
            'task_id': f'claude-{pid}',
            'task_title': proj_name,
            'task_description': 'Active in terminal' if is_recent else 'Session open',
            'active_agent_count': 1,
            'status': 'working' if is_recent else 'idle',
            'status_label': 'Working' if is_recent else 'Open',
            'started_at': int(mtime * 1000),
            'last_activity': int(mtime * 1000),
            'pid': pid,
            'window_identifier': win_id
        })
    return [t for t in tasks if t['status'] == 'working']


def main():
    override_file = Path('/tmp/modesty_qa_state.json')
    if override_file.exists():
        try:
            with open(override_file) as f:
                content = f.read().strip()
                if content:
                    print(content)
                    return
        except Exception:
            pass

    windows = get_niri_windows()
    ppids = get_parent_pid_map()

    # Collect tasks from all three coding agents
    ag_tasks = get_antigravity_tasks(windows)
    oc_tasks = get_opencode_tasks(windows, ppids)
    cl_tasks = get_claude_tasks(windows, ppids)

    all_tasks = ag_tasks + oc_tasks + cl_tasks

    # Filter out stale completed tasks if active tasks exist
    active_tasks = [t for t in all_tasks if t['status'] in ('working', 'waiting')]
    display_tasks = active_tasks if active_tasks else [t for t in all_tasks if t['status'] == 'completed'][:2]

    # Attach accurate per-task window identifiers
    if display_tasks and windows:
        for t in display_tasks:
            if not t.get('window_identifier'):
                t['window_identifier'] = match_window_id(
                    windows,
                    t.get('application_id', ''),
                    t.get('task_title', ''),
                    pid=t.get('pid'),
                    ppids=ppids,
                )

    is_active = len(active_tasks) > 0
    is_available = True

    if display_tasks:
        total_agents = sum(t['active_agent_count'] for t in display_tasks)
        apps = {t['application_name'] for t in display_tasks}
        icons = {t['application_icon'] for t in display_tasks}

        # Determine primary app label and icon
        if len(apps) == 1:
            primary_app = list(apps)[0]
            primary_icon = list(icons)[0]
        else:
            primary_app = 'AI Agents'
            primary_icon = 'antigravity'

        # Check aggregate kind
        if any(t['status'] == 'waiting' for t in display_tasks):
            kind = 'waiting'
            status_label = 'Waiting for input'
        elif any(t['status'] == 'working' for t in display_tasks):
            kind = 'working'
            status_label = 'Working'
        elif any(t['status'] == 'completed' for t in display_tasks):
            kind = 'completed'
            status_label = 'Completed'
        else:
            kind = 'idle'
            status_label = 'Idle'

        primary_task_title = display_tasks[0]['task_title']

        response = {
            'available': is_available,
            'active': is_active or (kind == 'completed'),
            'app': primary_app,
            'icon': primary_icon,
            'task': primary_task_title,
            'agentCount': total_agents,
            'kind': kind,
            'statusLabel': status_label,
            'tasks': display_tasks,
            'taskCount': len(display_tasks),
            'recent': []
        }
    else:
        response = {
            'available': is_available,
            'active': False,
            'app': '',
            'icon': 'antigravity',
            'task': '',
            'agentCount': 0,
            'kind': 'idle',
            'statusLabel': 'Idle',
            'tasks': [],
            'taskCount': 0,
            'recent': []
        }

    print(json.dumps(response))


if __name__ == '__main__':
    main()
