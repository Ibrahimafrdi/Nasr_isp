// backfill_employee_payroll.js
//
// Idempotent backfill for `employee_payroll/{employeeId}` from `employees`.
// Dry run by default. Pass --apply to write to Firestore.
//
// Usage:
//   node backfill_employee_payroll.js            # dry-run preview
//   node backfill_employee_payroll.js --apply    # write missing/out-of-sync docs
//
// Needs ./serviceAccountKey.json (or set GOOGLE_APPLICATION_CREDENTIALS).

const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const path = require('path');

const APPLY = process.argv.includes('--apply');

const keyPath =
  process.env.GOOGLE_APPLICATION_CREDENTIALS ||
  path.join(__dirname, 'serviceAccountKey.json');

initializeApp({ credential: cert(require(keyPath)) });
const db = getFirestore();

async function main() {
  const empSnap = await db.collection('employees').get();
  const payrollSnap = await db.collection('employee_payroll').get();

  const existingPayroll = {};
  payrollSnap.forEach((doc) => {
    existingPayroll[doc.id] = doc.data();
  });

  const ops = [];
  let skipped = 0;

  empSnap.forEach((doc) => {
    const data = doc.data();
    const salary = typeof data.salary === 'number' ? data.salary : 0;
    const current = existingPayroll[doc.id];

    if (current && current.salary === salary) {
      skipped++;
      return;
    }

    const action = current ? 'UPDATE' : 'CREATE';
    console.log(
      `${action} employee_payroll/${doc.id} (${data.name || 'Unnamed'}): salary -> ${salary}`
    );
    ops.push({ ref: db.collection('employee_payroll').doc(doc.id), salary });
  });

  console.log(
    `\nSummary: ${ops.length} to write, ${skipped} already up-to-date (${empSnap.size} total employees).`
  );

  if (!APPLY) {
    console.log('Dry run complete. Re-run with --apply to commit changes.');
    return;
  }

  // Commit in batches of 450 to stay well under Firestore's 500-op batch limit.
  const BATCH_LIMIT = 450;
  for (let i = 0; i < ops.length; i += BATCH_LIMIT) {
    const batch = db.batch();
    const slice = ops.slice(i, i + BATCH_LIMIT);
    for (const op of slice) {
      batch.set(op.ref, { salary: op.salary }, { merge: true });
    }
    await batch.commit();
  }

  console.log(`Applied ${ops.length} employee_payroll writes.`);
}

main().catch((err) => {
  console.error('Backfill failed:', err);
  process.exit(1);
});
