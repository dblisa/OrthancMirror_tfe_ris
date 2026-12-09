
// On récupère les éléments HTML dont nous avons besoin
const searchForm = document.getElementById("patient-search-form");
const nameInput = document.getElementById("patient-name");
const resultsSection = document.getElementById("search-results");

// On écoute l'envoi du formulaire
searchForm.addEventListener("submit", async function(event) {

    // Empêche le navigateur de recharger la page
    event.preventDefault();

    // Récupère le prénom saisi
    const name = nameInput.value.trim();

    // Affiche un message pendant la recherche
    resultsSection.innerHTML = "<h2>Résultats de recherche</h2><p>Recherche en cours...</p>";
    try {

        // Envoie le prénom au backend FastAPI
        const response = await fetch(
            `/api/patients/search?name=${encodeURIComponent(name)}`
        );

        // Transforme la réponse JSON en objet JavaScript
        if (!response.ok) {
            throw new Error("Impossible de communiquer avec le serveur.");
        }

        const data = await response.json();

        // Vérifie si des patients ont été trouvés
        if (data.patients.length === 0) {

            resultsSection.innerHTML = `
                <h2>Résultats de recherche</h2>
                <p>Aucun patient trouvé.</p>
            `;

        } else {

            resultsSection.innerHTML = `
                <h2>Résultats de recherche</h2>
            `;

            // Parcourt les patients trouvés
            data.patients.forEach(patient => {

                const patientElement = document.createElement("div");

                patientElement.innerHTML = `
                    <h3>${patient.first_name} ${patient.last_name}</h3>
                    <p>Identifiant GNU Health : ${patient.gnuhealth_patient_id}</p>
                `;

                resultsSection.appendChild(patientElement);

            });

        }

    } catch (error) {

        console.error("Erreur lors de la recherche :", error);

        resultsSection.innerHTML = `
            <h2>Résultats de recherche</h2>
            <p>Une erreur est survenue pendant la recherche. Veuillez réessayer.</p>
        `;

    }
});
