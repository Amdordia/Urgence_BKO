import urllib.request
import urllib.parse
import json

def fetch_pharmacies():
    overpass_url = "http://overpass-api.de/api/interpreter"
    overpass_query = """
    [out:json][timeout:25];
    area["name"="Bamako"]->.searchArea;
    node["amenity"="pharmacy"](area.searchArea);
    out body;
    """
    
    print("Envoi de la requête à l'API Overpass...")
    
    data = urllib.parse.urlencode({'data': overpass_query}).encode('utf-8')
    headers = {
        'User-Agent': 'UrgenceBKO/1.0'
    }
    req = urllib.request.Request(overpass_url, data=data, headers=headers)
    
    try:
        with urllib.request.urlopen(req) as response:
            result = json.loads(response.read().decode('utf-8'))
    except Exception as e:
        print(f"Erreur lors de la requête API: {e}")
        return

    pharmacies = []
    
    for element in result.get('elements', []):
        if element['type'] == 'node':
            tags = element.get('tags', {})
            
            nom = tags.get('name', 'Pharmacie Inconnue')
            lat = element.get('lat')
            lng = element.get('lon')
            telephone = tags.get('phone') or tags.get('contact:phone') or ''
            
            pharmacy_data = {
                'nom': nom,
                'lat': lat,
                'lng': lng
            }
            
            if telephone:
                pharmacy_data['telephone'] = telephone
                
            pharmacies.append(pharmacy_data)
            
    output_file = 'pharmacies_bamako_brut.json'
    with open(output_file, 'w', encoding='utf-8') as f:
        json.dump(pharmacies, f, ensure_ascii=False, indent=2)
        
    print(f"Terminé ! {len(pharmacies)} pharmacies récupérées et sauvegardées dans '{output_file}'.")

if __name__ == "__main__":
    fetch_pharmacies()
