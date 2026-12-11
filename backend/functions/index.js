const {onRequest} = require('firebase-functions/v2/https')
const {initializeApp} = require('firebase-admin/app')
const {getAuth} = require('firebase-admin/auth')
const {getFirestore, FieldValue} = require('firebase-admin/firestore')
initializeApp()
const db = getFirestore()
const total = db.doc('pricePilotStats/sriLanka')
exports.savings = onRequest(async (req, res) => {
  res.set('Cache-Control', 'no-store')
  if (req.method === 'GET') {
    return res.json({total: (await total.get()).get('total') ?? 0})
  }
  if (req.method !== 'POST') return res.sendStatus(405)
  try {
    const claims = await getAuth().verifyIdToken((req.get('Authorization') || '').replace(/^Bearer /, ''))
    if (claims.firebase.sign_in_provider !== 'anonymous') return res.sendStatus(403)
  } catch { return res.sendStatus(401) }
  const {id, amount} = req.body || {}
  if (typeof id !== 'string' || !/^[a-f0-9]{8}-(?:[a-f0-9]{4}-){3}[a-f0-9]{12}$/i.test(id)
      || !Number.isSafeInteger(amount) || amount < 1 || amount > 10000000) return res.sendStatus(400)
  const report = db.doc('pricePilotReports/' + id.toLowerCase())
  await db.runTransaction(async tx => {
    if ((await tx.get(report)).exists) return
    tx.create(report, {amount, reportedAt: FieldValue.serverTimestamp()})
    tx.set(total, {total: FieldValue.increment(amount)}, {merge:true})
  })
  return res.status(204).end()
})
