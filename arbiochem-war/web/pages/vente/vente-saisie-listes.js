(function (window, $) {
    'use strict';
    var chargements = {};

    function remplacerRecherche(id, libelle) {
        var valeur = document.getElementById(id);
        var texte = document.getElementById(id + 'libelle');
        if (!valeur || !texte) return null;

        var liste = document.createElement('select');
        liste.id = id;
        liste.name = id;
        liste.className = 'form-control';
        liste.style.width = '100%';
        liste.setAttribute('aria-label', libelle);
        liste.add(new Option('-- choisir --', '', !valeur.value, !valeur.value));
        if (valeur.value) {
            liste.add(new Option(texte.value || valeur.value, valeur.value, true, true));
        }

        var bloc = valeur.parentNode;
        if (id === 'idClient' && bloc.parentNode.classList.contains('gap-2')) {
            bloc = bloc.parentNode;
        }
        bloc.parentNode.replaceChild(liste, bloc);
        return $(liste);
    }

    function listeLocale(liste) {
        liste.select2({
            width: '100%',
            placeholder: '-- choisir --',
            allowClear: true
        });
    }

    function charger(type, client) {
        var cle = type + ':' + (client || '');
        if (!chargements[cle]) {
            chargements[cle] = $.getJSON(window.venteSaisieChoixUrl, {
                type: type,
                client: client || '',
                q: '',
                all: '1'
            });
        }
        return chargements[cle];
    }

    function remplir(liste, donnees) {
        var courant = liste.val();
        var valeurs = {};
        if (liste.hasClass('select2-hidden-accessible')) {
            liste.select2('destroy');
        }
        liste.empty().append(new Option('-- choisir --', '', !courant, !courant));
        donnees.forEach(function (donnee) {
            valeurs[donnee.id] = donnee;
            liste.append(new Option(donnee.text, donnee.id, false, donnee.id === courant));
        });
        if (courant && !valeurs[courant]) {
            liste.append(new Option(courant, courant, true, true));
        }
        liste.data('choixParId', valeurs);
        listeLocale(liste);
    }

    function chargerLignesClient() {
        var client = $('#idClient').val();
        if (!client) return;
        charger('produit', client).done(function (donnees) {
            $('.choix-produit-facture').each(function () {
                remplir($(this), donnees);
            });
        });
        charger('compte', client).done(function (donnees) {
            $('.choix-compte-facture').each(function () {
                remplir($(this), donnees);
            });
        });
    }

    function choisirValeur(id, valeur) {
        var champ = document.getElementById(id);
        if (champ) champ.value = valeur == null ? '' : valeur;
    }

    function choisirCompte(numero, compte) {
        var liste = $('#compte_' + numero);
        if (!liste.length) return;
        if (compte && !liste.find('option').filter(function () {
            return this.value === compte;
        }).length) {
            liste.append(new Option(compte, compte));
        }
        liste.val(compte || '');
        liste.trigger('change');
    }

    function activerLigne(numero) {
        var produit = remplacerRecherche('idProduit_' + numero, 'Produit de la facture');
        if (produit) {
            produit.addClass('choix-produit-facture');
            listeLocale(produit);
            produit.on('select2:select', function (evenement) {
                var choix = produit.data('choixParId')[evenement.params.data.id];
                if (!choix) return;
                choisirValeur('designation_' + numero, choix.designation);
                choisirValeur('pu_' + numero, choix.pu);
                choisirValeur('unite_' + numero, choix.unite);
                choisirValeur('unitelib_' + numero, choix.unitelib);
                choisirValeur('tva_' + numero, choix.tva);
                choisirValeur('calorie_' + numero, choix.calorie);
                choisirCompte(numero, choix.compte);
                if (typeof window.calculerMontant === 'function') {
                    window.calculerMontant(numero);
                }
            });
            produit.on('select2:clear', function () {
                ['designation', 'pu', 'unite', 'unitelib', 'tva', 'calorie'].forEach(function (champ) {
                    choisirValeur(champ + '_' + numero, '');
                });
                choisirCompte(numero, '');
                if (typeof window.calculerMontant === 'function') {
                    window.calculerMontant(numero);
                }
            });
        }

        var prevision = remplacerRecherche('idPrevision_' + numero, 'Prévision facultative');
        if (prevision) {
            listeLocale(prevision);
            charger('prevision').done(function (donnees) {
                remplir(prevision, donnees);
            });
        }

        var compte = remplacerRecherche('compte_' + numero, 'Compte de vente');
        if (compte) {
            compte.addClass('choix-compte-facture');
            listeLocale(compte);
        }
    }

    function activerClient(avecFacture, idChamp) {
        var client = remplacerRecherche(idChamp, 'Client');
        if (!client) return;
        listeLocale(client);
        charger('client').done(function (donnees) {
            remplir(client, donnees);
            if (avecFacture) chargerLignesClient();
        });
        if (avecFacture) {
            client.on('select2:select', function (evenement) {
                var choix = client.data('choixParId')[evenement.params.data.id];
                if (!choix) return;
                var echeance = document.getElementById('echeancefacture');
                if (echeance && choix.echeance != null) {
                    echeance.value = choix.echeance;
                    if (typeof window.changerValeur === 'function') window.changerValeur();
                }
                $('.choix-produit-facture').each(function () {
                    var numero = this.id.split('_')[1];
                    $(this).val(null).trigger('change');
                    ['designation', 'pu', 'unite', 'unitelib', 'tva', 'calorie'].forEach(function (champ) {
                        choisirValeur(champ + '_' + numero, '');
                    });
                    choisirCompte(numero, '');
                    if (typeof window.calculerMontant === 'function') {
                        window.calculerMontant(numero);
                    }
                });
                chargerLignesClient();
            });
        }
    }

    window.activerListesFacture = function () {
        if (!$.fn.select2) return;
        activerClient(true, 'idClient');
        function initialiserLignes() {
            var nombre = Number($('#nombreLigne').val()) || 0;
            for (var i = 0; i < nombre; i++) activerLigne(i);
        }
        initialiserLignes();
        chargerLignesClient();
        var conteneur = document.getElementById('butfillejsp');
        if (conteneur && window.MutationObserver) {
            var attente = null;
            new MutationObserver(function () {
                window.clearTimeout(attente);
                attente = window.setTimeout(initialiserLignes, 0);
            }).observe(conteneur, {childList: true, subtree: true});
        }
    };

    window.activerListeClientCaisse = function () {
        if ($.fn.select2) activerClient(false, 'idtiers');
    };
}(window, jQuery));
