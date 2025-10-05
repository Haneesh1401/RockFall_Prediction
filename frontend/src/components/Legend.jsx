import React from 'react';
import { Box, Typography, Paper, Chip } from '@mui/material';

export default function Legend() {
  const legendItems = [
    { color: '#FFEDA0', label: 'Low Risk (0.0 - 0.2)', icon: '🟢' },
    { color: '#FC4E2A', label: 'Moderate Risk (0.2 - 0.4)', icon: '🟡' },
    { color: '#E31A1C', label: 'High Risk (0.4 - 0.6)', icon: '🟠' },
    { color: '#BD0026', label: 'Very High Risk (0.6 - 0.8)', icon: '🔴' },
    { color: '#800026', label: 'Extreme Risk (0.8+)', icon: '⚠️' },
  ];

  return (
    <Paper elevation={3} sx={{ padding: 3, margin: 2, maxWidth: 350, borderRadius: 2 }}>
      <Typography variant="h6" gutterBottom sx={{ color: 'primary.main', fontWeight: 'bold' }}>
        Risk Legend
      </Typography>
      {legendItems.map((item, index) => (
        <Box key={index} sx={{ display: 'flex', alignItems: 'center', marginBottom: 1.5 }}>
          <Chip
            label={item.icon}
            sx={{
              backgroundColor: item.color,
              color: '#000',
              fontWeight: 'bold',
              marginRight: 2,
              border: '1px solid #555',
              borderRadius: 1,
              width: 30,
              height: 30,
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          />
          <Typography variant="body2" sx={{ fontWeight: 'medium' }}>{item.label}</Typography>
        </Box>
      ))}
      <Typography variant="caption" color="text.secondary" sx={{ marginTop: 2, display: 'block', fontStyle: 'italic' }}>
        Risk levels are based on probability scores from the rockfall prediction model. Higher risks indicate greater likelihood of rockfall events.
      </Typography>
    </Paper>
  );
}
