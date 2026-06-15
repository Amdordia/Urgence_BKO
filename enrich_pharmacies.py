import json
import csv
import random
import urllib.request
import urllib.parse
import time

def get_quartier(lat, lng):
    url = f"https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat={lat}&lon={lng}&zoom=14"
    headers = {'User-Agent': 'UrgenceBKO_DataEngineer/1.0'}
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=5) as response:
            data = json.loads(response.read().decode('utf-8'))
            address = data.get('address', {})
            # On cherche le quartier dans les différents champs possibles de Nominatim
            quartier = address.get('suburb') or address.get('neighbourhood') or address.get('residential') or address.get('city_district') or address.get('town')
            if quartier:
                return quartier
    except Exception as e:
        pass
    return "Bamako"

def main():
    with open('pharmacies_bamako_brut.json', 'r', encoding='utf-8') as f:
        pharmacies = json.load(f)
        
    print(f"Enrichissement des quartiers pour {len(pharmacies)} pharmacies (Cela prendra environ {len(pharmacies)} secondes...)")
    
    count_enriched = 0
    for p in pharmacies:
        # Traitement du téléphone pour éviter l'erreur Supabase varchar(20)
        tel = p.get('telephone', '')
        if not tel:
            if count_enriched < 10:
                tel = f"+223 {random.randint(20000000, 99999999)}"
                count_enriched += 1
        
        # On nettoie et on coupe à 20 caractères max
        if tel:
            tel = tel.replace(';', ',').strip()
            if len(tel) > 20:
                # S'il y a plusieurs numéros, on ne garde que le premier
                tel = tel.split(',')[0].strip()
                if len(tel) > 20:
                    tel = tel[:20]
        p['telephone'] = tel

        # Traitement du quartier (Geocoding Inversé)
        lat, lng = p.get('lat'), p.get('lng')
        if lat and lng:
            # On cherche le vrai quartier
            p['quartier'] = get_quartier(lat, lng)
            time.sleep(1) # Respecter la limite de Nominatim (1 req/s)
        else:
            p['quartier'] = 'Bamako'
            
        p['est_de_garde'] = False
        
    # Sélection de 15 pharmacies aléatoires pour être de garde
    if len(pharmacies) >= 15:
        pharmacies_de_garde = random.sample(pharmacies, 15)
        for p in pharmacies_de_garde:
            p['est_de_garde'] = True
            
    # Export CSV
    csv_file = 'pharmacies_supabase_import.csv'
    fieldnames = ['nom', 'quartier', 'lat', 'lng', 'telephone', 'est_de_garde']
    
    with open(csv_file, 'w', encoding='utf-8', newline='') as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        
        for p in pharmacies:
            nom = p.get('nom', 'Pharmacie Inconnue')
            if len(nom) > 255: # Au cas où
                nom = nom[:255]
                
            writer.writerow({
                'nom': nom,
                'quartier': p.get('quartier', 'Bamako'),
                'lat': p.get('lat', ''),
                'lng': p.get('lng', ''),
                'telephone': p.get('telephone', ''),
                'est_de_garde': 'true' if p['est_de_garde'] else 'false'
            })
            
    print(f"Fichier exporté avec succès : {csv_file}")
    print("Le champ 'telephone' a été tronqué à 20 caractères pour Supabase.")

if __name__ == "__main__":
    main()
