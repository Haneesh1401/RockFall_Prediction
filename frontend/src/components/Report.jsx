import React, { useState } from 'react';
import {
  Box,
  Typography,
  Paper,
  TextField,
  Button,
  List,
  ListItem,
  ListItemText,
  Divider,
} from '@mui/material';

export default function Report({ geojson, onMineLocationChange, reports, onReportSubmit }) {
  const [mineName, setMineName] = useState('');
  const [latitude, setLatitude] = useState('');
  const [longitude, setLongitude] = useState('');
  const [description, setDescription] = useState('');

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!mineName || !latitude || !longitude) {
      alert('Please fill in mine name, latitude, and longitude.');
      return;
    }
    const latNum = parseFloat(latitude);
    const lonNum = parseFloat(longitude);
    if (isNaN(latNum) || isNaN(lonNum)) {
      alert('Latitude and Longitude must be valid numbers.');
      return;
    }
    const report = {
      mine_name: mineName,
      latitude: latNum,
      longitude: lonNum,
      description,
    };
    onReportSubmit(report);
    onMineLocationChange({
      name: mineName,
      latitude: latNum,
      longitude: lonNum,
      description,
    });
    // Clear form
    setMineName('');
    setLatitude('');
    setLongitude('');
    setDescription('');
  };

  if (!geojson) {
    return (
      <Box sx={{ padding: 2 }}>
        <Typography variant="h6" sx={{ color: 'text.secondary' }}>No prediction data available for report. Run predict.py to generate data.</Typography>
      </Box>
    );
  }

  const riskLevels = {
    low: { label: 'Low Risk (0.0 - 0.2)', count: 0 },
    moderate: { label: 'Moderate Risk (0.2 - 0.4)', count: 0 },
    high: { label: 'High Risk (0.4 - 0.6)', count: 0 },
    veryHigh: { label: 'Very High Risk (0.6 - 0.8)', count: 0 },
    extreme: { label: 'Extreme Risk (0.8+)', count: 0 },
  };

  const dangerLevels = {
    'Very Low Danger': 0,
    'Low Danger': 0,
    'Medium Danger': 0,
    'High Danger': 0,
    'Critical Danger': 0,
  };

  const getRiskLevel = (risk) => {
    if (risk > 0.8) return 'extreme';
    if (risk > 0.6) return 'veryHigh';
    if (risk > 0.4) return 'high';
    if (risk > 0.2) return 'moderate';
    return 'low';
  };

  let totalRisk = 0;
  let highRiskCount = 0;
  geojson.features.forEach((feature) => {
    const risk = feature.properties?.risk || 0;
    const level = getRiskLevel(risk);
    riskLevels[level].count += 1;
    totalRisk += risk;
    if (risk > 0.8) highRiskCount += 1;

    // Count danger levels if available
    const danger = feature.properties?.danger_level;
    if (danger && dangerLevels.hasOwnProperty(danger)) {
      dangerLevels[danger] += 1;
    }
  });

  const averageRisk = (totalRisk / geojson.features.length) || 0;
  const maxRisk = Math.max(...geojson.features.map(f => f.properties?.risk || 0));
  const highRiskColor = highRiskCount > 0 ? 'error.main' : 'success.main';
  const highRiskText = `High Risk Areas (>80%): ${highRiskCount}`;

  return (
    <Paper sx={{ padding: 2, maxWidth: 400, margin: 2 }}>
      <Typography variant="h6" gutterBottom>
        Rockfall Risk Report
      </Typography>

      <Box
        component="form"
        onSubmit={handleSubmit}
        sx={{ display: 'flex', flexDirection: 'column', gap: 2, mb: 2 }}
      >
        <TextField
          label="Mine Name"
          value={mineName}
          onChange={(e) => setMineName(e.target.value)}
          required
        />
        <TextField
          label="Latitude"
          value={latitude}
          onChange={(e) => setLatitude(e.target.value)}
          required
          type="number"
          inputProps={{ step: 'any' }}
        />
        <TextField
          label="Longitude"
          value={longitude}
          onChange={(e) => setLongitude(e.target.value)}
          required
          type="number"
          inputProps={{ step: 'any' }}
        />
        <TextField
          label="Description"
          value={description}
          onChange={(e) => setDescription(e.target.value)}
          multiline
          rows={3}
        />
        <Button variant="contained" type="submit">
          Submit Report
        </Button>
      </Box>

      <Divider sx={{ my: 2 }} />

      <Typography variant="h6" gutterBottom>
        Submitted Reports
      </Typography>
      <List>
        {reports.map((report, index) => (
          <ListItem key={index} disablePadding>
            <ListItemText
              primary={`${report.mine_name} (${report.latitude.toFixed(6)}, ${report.longitude.toFixed(6)})`}
              secondary={report.description}
            />
          </ListItem>
        ))}
      </List>

      <Typography variant="body1" gutterBottom sx={{ fontWeight: 'bold', color: 'primary.main' }}>
        Prediction Summary
      </Typography>
      <Typography variant="body2" gutterBottom>
        Total Areas Analyzed: {geojson.features.length}
      </Typography>
      <Typography variant="body2" gutterBottom>
        Average Risk Score: {(averageRisk * 100).toFixed(2)}%
      </Typography>
      <Typography variant="body2" gutterBottom>
        Maximum Risk Score: {(maxRisk * 100).toFixed(2)}%
      </Typography>
      <Typography variant="body2" gutterBottom sx={{ color: highRiskColor }}>
        High Risk Areas (above 80%): {highRiskCount}
      </Typography>

      <Divider sx={{ my: 2 }} />

      <Typography variant="subtitle1" gutterBottom sx={{ fontWeight: 'bold' }}>
        Risk Level Distribution
      </Typography>
      <List dense>
        {Object.entries(riskLevels).map(([key, { label, count }]) => (
          <ListItem key={key} disablePadding>
            <ListItemText primary={`${label}: ${count}`} />
          </ListItem>
        ))}
      </List>

      <Divider sx={{ my: 2 }} />

      <Typography variant="subtitle1" gutterBottom sx={{ fontWeight: 'bold' }}>
        Danger Level Distribution
      </Typography>
      <List dense>
        {Object.entries(dangerLevels).map(([level, count]) => (
          <ListItem key={level} disablePadding>
            <ListItemText primary={`${level}: ${count}`} />
          </ListItem>
        ))}
      </List>
    </Paper>
  );
}
