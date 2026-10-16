function firestoreStore(db) {
  return {transact: (key, update) => db.runTransaction(async transaction => {
    const ref = db.collection('emailCodes').doc(key);
    const snapshot = await transaction.get(ref);
    const previous = snapshot.exists ? snapshot.data() : undefined;
    if (previous?.deleteAfter?.toMillis) previous.deleteAfter = previous.deleteAfter.toMillis();
    const {value, result} = update(previous);
    if (value !== undefined) transaction.set(ref, {...value, deleteAfter: new Date(value.deleteAfter)});
    return result;
  })};
}
module.exports = {firestoreStore};
