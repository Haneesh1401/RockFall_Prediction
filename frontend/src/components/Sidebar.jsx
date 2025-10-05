import React from 'react';
import {
  Box,
  Typography,
  FormControl,
  FormLabel,
  FormGroup,
  FormControlLabel,
  Checkbox,
  Slider,
  Divider,
  Button,
} from '@mui/material';

export default function Sidebar({ riskFilters, onRiskFiltersChange, riskRange, onRiskRangeChange, onToggleReport, showReport }) {
  const handleFilterChange = (event) => {
    const { name, checked } = event.target;
    onRiskFiltersChange({
      ...riskFilters,
      [name]: checked,
    });
  };

  const handleRangeChange = (event, newValue) => {
    onRiskRangeChange(newValue);
  };

  return (
    <Box sx={{ width: 320, padding: 3, backgroundColor: 'background.paper', height: '100vh', overflowY: 'auto', boxShadow: 2 }}>
      <Typography variant="h6" gutterBottom sx={{ color: 'primary.main', fontWeight: 'bold' }}>
        Rockfall Risk Filters
      </Typography>

      <Divider sx={{ marginBottom: 3 }} />

      <FormControl component="fieldset" sx={{ marginBottom: 4 }}>
        <FormLabel component="legend" sx={{ fontWeight: 'medium', color: 'text.primary' }}>Risk Levels</FormLabel>
        <FormGroup sx={{ mt: 1 }}>
          <FormControlLabel
            control={
              <Checkbox
                checked={riskFilters.low}
                onChange={handleFilterChange}
                name="low"
                sx={{ '&.Mui-checked': { color: '#FFEDA0' } }}
              />
            }
            label="Low Risk (0.0 - 0.2)"
          />
          <FormControlLabel
            control={
              <Checkbox
                checked={riskFilters.moderate}
                onChange={handleFilterChange}
                name="moderate"
                sx={{ '&.Mui-checked': { color: '#FC4E2A' } }}
              />
            }
            label="Moderate Risk (0.2 - 0.4)"
          />
          <FormControlLabel
            control={
              <Checkbox
                checked={riskFilters.high}
                onChange={handleFilterChange}
                name="high"
                sx={{ '&.Mui-checked': { color: '#E31A1C' } }}
              />
            }
            label="High Risk (0.4 - 0.6)"
          />
          <FormControlLabel
            control={
              <Checkbox
                checked={riskFilters.veryHigh}
                onChange={handleFilterChange}
                name="veryHigh"
                sx={{ '&.Mui-checked': { color: '#BD0026' } }}
              />
            }
            label="Very High Risk (0.6 - 0.8)"
          />
          <FormControlLabel
            control={
              <Checkbox
                checked={riskFilters.extreme}
                onChange={handleFilterChange}
                name="extreme"
                sx={{ '&.Mui-checked': { color: '#800026' } }}
              />
            }
            label="Extreme Risk (0.8+)"
          />
        </FormGroup>
      </FormControl>

      <Divider sx={{ marginBottom: 3 }} />

      <Typography variant="subtitle1" gutterBottom sx={{ fontWeight: 'medium' }}>
        Risk Range Slider
      </Typography>
      <Slider
        value={riskRange}
        onChange={handleRangeChange}
        valueLabelDisplay="auto"
        min={0}
        max={1}
        step={0.1}
        marks={[
          { value: 0, label: '0' },
          { value: 0.5, label: '0.5' },
          { value: 1, label: '1' },
        ]}
        sx={{
          color: 'primary.main',
          '& .MuiSlider-thumb': {
            backgroundColor: 'primary.main',
          },
          '& .MuiSlider-track': {
            backgroundColor: 'primary.main',
          },
        }}
      />

      <Typography variant="body2" color="text.secondary" sx={{ marginTop: 1, marginBottom: 3 }}>
        Current range: {riskRange[0].toFixed(1)} - {riskRange[1].toFixed(1)}
      </Typography>

      <Button variant="contained" color="primary" onClick={onToggleReport} fullWidth sx={{ mt: 2, py: 1.5, fontWeight: 'bold' }}>
        {showReport ? 'Hide Report' : 'Show Report'}
      </Button>
    </Box>
  );
}
