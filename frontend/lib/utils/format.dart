/// Formatage des montants en FCFA, partagé par tous les écrans.
library;

/// 650000 -> « 650 000 » (espace fine insécable entre les milliers).
String formatMontant(num montant) {
  final chiffres = montant.round().abs().toString();
  final tampon = StringBuffer(montant < 0 ? '-' : '');
  for (var i = 0; i < chiffres.length; i++) {
    if (i > 0 && (chiffres.length - i) % 3 == 0) tampon.write('\u202F');
    tampon.write(chiffres[i]);
  }
  return tampon.toString();
}

/// 650000 -> « 650 000 FCFA ».
String fcfa(num montant) => '${formatMontant(montant)} FCFA';

/// 650000 -> « 650 000 F » (forme courte pour les badges et tableaux).
String fcfaCourt(num montant) => '${formatMontant(montant)} F';
