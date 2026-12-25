// rpcd ucode plugin for the web UI's firmware page and its trial banner
// (cortex/slot.js) on the Richerlink RH821GWV-DG. The UI knows one object name,
// "g2425g.slot", so this answers under it, with the fields of the Nokia
// G-2425G's plugin (configs/files/usr/share/rpcd/ucode/g2425g-slot.uc in the
// parent, not in this image).
//
//   status                -> { available, state, record, deadman, max_fail,
//                              next_slot, default_slot }
//   keep      { dry_run } -> { ok, dry_run, output, save_dir, status }
//   revert    { dry_run } -> { ok, dry_run, output, rebooting }
//   keepalive             -> { ok: false, deadman }: see below
//
// There are no Nokia boot flags here. /sbin/boot-guard and the stub in front
// of the kernel decide, by one mark in flash:
//
//   GOOD  committed: this start works, the next one is OpenWrt again
//   USE1  trial: the first start after an install or upgrade
//   USE2  committed, but this start is still being judged: until that is over
//         (about a minute) the next start is stock. When the judging ended
//         without GOOD it is a trial
//   STOP  trial: the next start is stock unless it is kept after all
//   else  unknown
//
// Slot 'A' is stock slot 1, 'B' is slot 2. The Nokia's words in "record" are
// filled in from that, because the UI falls back on them. dry_run changes
// nothing; it is on unless the caller says false.
'use strict';

import { popen, access } from 'fs';

const GUARD = '/sbin/boot-guard';
/* one failed start is enough for the stub */
const MAX_FAIL = 1;

function run(cmd) {
	const p = popen(`${cmd} 2>&1`, 'r');

	if (!p)
		return { rc: -1, out: `cannot run ${cmd}` };

	const out = p.read('all');
	const rc = p.close();

	return { rc, out: trim(out ?? '') };
}

/* "boot-guard state" -> { mark, watch, remaining, limit, stock }, or null
   when there is no start mark (an image started from memory) */
function guard() {
	const r = access(GUARD, 'x') ? run(`${GUARD} state`) : null;
	const s = {};

	if (r?.rc !== 0)
		return null;

	for (let line in split(r.out, '\n')) {
		const m = match(line, /^([a-z]+)=([A-Za-z0-9:-]*)$/);

		if (m)
			s[m[1]] = m[1] == 'mark' ? m[2] : +m[2];
	}

	return s.mark ? s : null;
}

function status() {
	const g = guard();

	if (!g)
		return { available: false };

	const judged = g.watch == 1;
	const st = g.mark == 'GOOD' || (g.mark == 'USE2' && judged) ? 'committed' :
		g.mark in [ 'USE1', 'USE2', 'STOP' ] ? 'trial' : 'unknown';
	/* the stub starts OpenWrt on GOOD and TRY1 only */
	const next = g.mark in [ 'GOOD', 'TRY1' ] ? 'B' : 'A';
	const dflt = st == 'committed' ? 'B' : next;

	return {
		available: true,
		state: st,
		mark: g.mark,
		record: {
			commit: dflt == 'B' ? 1 : 0,
			next_active: next == 'B' ? 1 : 0,
			image0_is_valid: g.stock,
			image1_is_valid: 1,
			boot_fail_num: 0,
			active: 1,
			records_match: true
		},
		/* only a trial is counted down: USE2 ends well by itself */
		deadman: {
			armed: judged && st == 'trial',
			window: g.limit,
			remaining: judged && st == 'trial' ? g.remaining : null
		},
		max_fail: MAX_FAIL,
		next_slot: next,
		default_slot: dflt
	};
}

function log(msg) {
	system([ 'logger', '-t', 'rh821gwv-slot', msg ]);
}

const NO_MARK = 'There is no start mark: this image was started from memory.';

const methods = {
	status: {
		call: function() {
			return status();
		}
	},

	keep: {
		args: { dry_run: true },
		call: function(req) {
			const dry = req.args?.dry_run !== false;
			const g = guard();

			if (!g)
				return { ok: false, dry_run: dry, output: NO_MARK };
			if (dry)
				return { ok: true, dry_run: true, output: `start mark: ${g.mark} -> GOOD` };

			const r = run(`${GUARD} keep`);

			log(`keep (the mark was ${g.mark}): ${r.rc == 0 ? 'done' : 'FAILED: ' + r.out}`);

			/* save_dir: the UI says where the old state was saved */
			return { ok: r.rc == 0, dry_run: false, output: r.out, save_dir: 'the system log', status: status() };
		}
	},

	revert: {
		args: { dry_run: true },
		call: function(req) {
			const dry = req.args?.dry_run !== false;
			const g = guard();

			if (!g)
				return { ok: false, dry_run: dry, output: NO_MARK, rebooting: false };
			/* with nothing to start in slot 1 the bootloader would come back
			   to slot 2, and the stub would send it away again, for ever */
			if (g.stock != 1)
				return { ok: false, dry_run: dry, output: 'There is no stock firmware in slot 1.', rebooting: false };
			if (dry)
				return { ok: true, dry_run: true, output: `start mark: ${g.mark} -> STOP, then a restart`, rebooting: false };

			const r = run(`${GUARD} stock`);

			log(`return to stock (the mark was ${g.mark}): ${r.rc == 0 ? 'restarting' : 'FAILED: ' + r.out}`);
			/* in 3 seconds, so that this answer gets out. Not "-x /bin/sh":
			   start-stop-daemon would do nothing, as shell scripts run */
			if (r.rc == 0)
				system('start-stop-daemon -S -b -x /sbin/reboot -- -d 3');

			return { ok: r.rc == 0, dry_run: false, output: r.out, rebooting: r.rc == 0 };
		}
	},

	/* "More time": boot-guard's limit is fixed, on purpose. A router whose web
	   page can be opened keeps OpenWrt by itself within a minute or two. */
	keepalive: {
		call: function() {
			return { ok: false, deadman: status().deadman };
		}
	}
};

return { 'g2425g.slot': methods };
