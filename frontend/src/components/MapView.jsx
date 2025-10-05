import React, { useEffect, useState, useRef } from "react";
import { MapContainer, TileLayer, GeoJSON, Popup, Marker } from "react-leaflet";
import "leaflet/dist/leaflet.css";
import L from "leaflet";
import { Warning } from "@mui/icons-material";

export default function MapView({ riskFilters, riskRange, mineLocation, geojsonData }) {
  const [geojson, setGeojson] = useState(null);
  const [buzzerAlert, setBuzzerAlert] = useState(false);
  const audioContextRef = useRef(null);

  const playBuzzerSound = () => {
    if (!audioContextRef.current) {
      audioContextRef.current = new (window.AudioContext || window.webkitAudioContext)();
    }
    const context = audioContextRef.current;
    const oscillator = context.createOscillator();
    const gainNode = context.createGain();
    oscillator.connect(gainNode);
    gainNode.connect(context.destination);
    oscillator.frequency.setValueAtTime(800, context.currentTime);
    gainNode.gain.setValueAtTime(0.3, context.currentTime);
    oscillator.start(context.currentTime);
    oscillator.stop(context.currentTime + 0.5);
  };

  useEffect(() => {
    if (geojsonData) {
      setGeojson(geojsonData);
      // Check if any risk > 0.8 to trigger buzzer alert
      const hasHighRisk = geojsonData.features.some(feature => feature.properties?.risk > 0.8);
      setBuzzerAlert(hasHighRisk);
      // Play buzzer sound if alert is true
      if (hasHighRisk) {
        playBuzzerSound();
      }
    } else {
      // Fallback to sample data if no geojsonData provided
      const sample = {
        "type": "FeatureCollection",
        "features": [
          {
            "type":"Feature",
            "properties": {"risk": 0.2, "name":"Tile A"},
            "geometry": {"type":"Polygon","coordinates":[[[78.0,20.0],[78.01,20.0],[78.01,20.01],[78.0,20.01],[78.0,20.0]]]}
          },
          {
            "type":"Feature",
            "properties": {"risk": 0.85, "name":"Tile B"},
            "geometry": {"type":"Polygon","coordinates":[[[78.02,20.0],[78.03,20.0],[78.03,20.01],[78.02,20.01],[78.02,20.0]]]}
          },
          {
            "type":"Feature",
            "properties": {"risk": 0.45, "name":"Tile C"},
            "geometry": {"type":"Polygon","coordinates":[[[78.04,20.0],[78.05,20.0],[78.05,20.01],[78.04,20.01],[78.04,20.0]]]}
          },
          {
            "type":"Feature",
            "properties": {"risk": 0.1, "name":"Tile D"},
            "geometry": {"type":"Polygon","coordinates":[[[78.06,20.0],[78.07,20.0],[78.07,20.01],[78.06,20.01],[78.06,20.0]]]}
          }
        ]
      };
      setGeojson(sample);
      const hasHighRisk = sample.features.some(feature => feature.properties?.risk > 0.8);
      setBuzzerAlert(hasHighRisk);
      if (hasHighRisk) {
        playBuzzerSound();
      }
    }
  }, [geojsonData]);

  const getRiskLevel = (risk) => {
    if (risk > 0.8) return "extreme";
    if (risk > 0.6) return "veryHigh";
    if (risk > 0.4) return "high";
    if (risk > 0.2) return "moderate";
    return "low";
  };

  const shouldShowFeature = (feature) => {
    const risk = feature.properties?.risk || 0;
    const level = getRiskLevel(risk);
    const inRange = risk >= riskRange[0] && risk <= riskRange[1];
    return riskFilters[level] && inRange;
  };

  const style = (feature) => {
    const p = feature.properties?.risk || 0;
    const getColor = (p) => {
      if (p > 0.8) return "#800026";
      if (p > 0.6) return "#BD0026";
      if (p > 0.4) return "#E31A1C";
      if (p > 0.2) return "#FC4E2A";
      return "#FFEDA0";
    };
    return { fillColor: getColor(p), color: "#555", weight: 1, fillOpacity: 0.6 };
  };

  const onEachFeature = (feature, layer) => {
    if (feature.properties) {
      const risk = feature.properties.risk;
      const riskLevel = getRiskLevel(risk);
      const riskDescription = {
        low: "Low Risk",
        moderate: "Moderate Risk",
        high: "High Risk",
        veryHigh: "Very High Risk",
        extreme: "Extreme Risk"
      }[riskLevel];

      // Calculate centroid for lat/lng
      const coords = feature.geometry.coordinates[0];
      const lat = coords.reduce((sum, c) => sum + c[1], 0) / coords.length;
      const lng = coords.reduce((sum, c) => sum + c[0], 0) / coords.length;

      // Additional details from prediction data
      const dangerLevel = feature.properties.danger_level || riskDescription;
      const precipitation = feature.properties.precipitation ? feature.properties.precipitation.toFixed(2) : 'N/A';
      const temperature = feature.properties.temperature ? feature.properties.temperature.toFixed(2) : 'N/A';
      const groundDisplacement = feature.properties.ground_displacement ? feature.properties.ground_displacement.toFixed(2) : 'N/A';

      layer.bindPopup(`
        <div style="font-family: 'Roboto', sans-serif; padding: 15px; max-width: 300px; border-radius: 8px; background: #f9f9f9;">
          <h3 style="margin: 0 0 10px 0; color: #2e7d32; font-weight: bold;">${feature.properties.name || 'Unnamed Area'}</h3>
          <p style="margin: 5px 0;"><strong>Risk Level:</strong> ${riskDescription}</p>
          <p style="margin: 5px 0;"><strong>Danger Level:</strong> ${dangerLevel}</p>
          <p style="margin: 5px 0;"><strong>Risk Score:</strong> ${(risk * 100).toFixed(1)}%</p>
          <p style="margin: 5px 0;"><strong>Precipitation:</strong> ${precipitation} mm</p>
          <p style="margin: 5px 0;"><strong>Temperature:</strong> ${temperature} °C</p>
          <p style="margin: 5px 0;"><strong>Ground Displacement:</strong> ${groundDisplacement} m</p>
          <p style="margin: 5px 0;"><strong>Latitude:</strong> ${lat.toFixed(6)}</p>
          <p style="margin: 5px 0;"><strong>Longitude:</strong> ${lng.toFixed(6)}</p>
          <p style="margin: 10px 0 0 0; font-size: 14px; color: #666; font-style: italic;">
            This area has a ${riskDescription.toLowerCase()} of rockfall occurrence. Monitor closely if risk is high.
          </p>
        </div>
      `);
    }
  };

  const filteredGeojson = geojson ? {
    ...geojson,
    features: geojson.features.filter(shouldShowFeature)
  } : null;

  // Custom icon for mine location marker
  const mineIcon = new L.Icon({
    iconUrl: 'https://cdn-icons-png.flaticon.com/512/684/684908.png',
    iconSize: [32, 32],
    iconAnchor: [16, 32],
    popupAnchor: [0, -32],
  });

  return (
    <div style={{ flex: 1, display: 'flex', flexDirection: 'column' }}>
      <div style={{ padding: "20px", fontFamily: "Arial, sans-serif", backgroundColor: '#fff', borderBottom: '1px solid #ddd' }}>
        <h2 style={{ margin: 0, color: '#333' }}>Rockfall Risk Areas {buzzerAlert && <Warning style={{ color: 'red', fontSize: '2rem', marginLeft: '10px' }} />}</h2>
        <p style={{ fontSize: "16px", lineHeight: "1.5", margin: "10px 0 0 0", color: '#666' }}>
          Interactive map showing rockfall risk zones. Click on areas for detailed information.
        </p>
      </div>
      <MapContainer center={[20.005, 78.015]} zoom={14} style={{ height: "calc(100vh - 120px)", width: "100%" }}>
        <TileLayer url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png" />
        {filteredGeojson && <GeoJSON data={filteredGeojson} style={style} onEachFeature={onEachFeature} />}
        {mineLocation && (
          <Marker position={[mineLocation.latitude, mineLocation.longitude]} icon={mineIcon}>
            <Popup>
              <div style={{ fontFamily: 'Arial, sans-serif' }}>
                <h3>{mineLocation.name}</h3>
                <p>{mineLocation.description}</p>
                <p><strong>Latitude:</strong> {mineLocation.latitude}</p>
                <p><strong>Longitude:</strong> {mineLocation.longitude}</p>
              </div>
            </Popup>
          </Marker>
        )}
      </MapContainer>
    </div>
  );
}
