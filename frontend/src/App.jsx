import React, { useState, useEffect } from 'react';
import { Box, CssBaseline, AppBar, Toolbar, Typography, Button, ThemeProvider, createTheme } from '@mui/material';
import MapView from './components/MapView';
import Sidebar from './components/Sidebar';
import Legend from './components/Legend';
import Report from './components/Report';

const theme = createTheme({
  palette: {
    primary: {
      main: '#2e7d32', // Dark green for nature/earth theme
    },
    secondary: {
      main: '#ff5722', // Orange for alerts
    },
    background: {
      default: '#f5f5f5',
      paper: '#ffffff',
    },
  },
  typography: {
    fontFamily: '"Roboto", "Helvetica", "Arial", sans-serif',
    h6: {
      fontWeight: 600,
    },
  },
  components: {
    MuiAppBar: {
      styleOverrides: {
        root: {
          backgroundColor: '#2e7d32',
          boxShadow: '0 2px 4px rgba(0,0,0,0.1)',
        },
      },
    },
    MuiPaper: {
      styleOverrides: {
        root: {
          borderRadius: 8,
          boxShadow: '0 4px 6px rgba(0,0,0,0.1)',
        },
      },
    },
  },
});

export default function App() {
  const [riskFilters, setRiskFilters] = useState({
    low: true,
    moderate: true,
    high: true,
    veryHigh: true,
    extreme: true,
  });

  const [riskRange, setRiskRange] = useState([0, 1]);

  const [mineLocation, setMineLocation] = useState(null);
  const [showReport, setShowReport] = useState(false);
  const [geojsonData, setGeojsonData] = useState(null);
  const [reports, setReports] = useState([]);

  const handleMineLocationChange = (location) => {
    setMineLocation(location);
  };

  const handleGeojsonChange = (geojson) => {
    setGeojsonData(geojson);
  };

  // Fetch prediction data from backend API
  useEffect(() => {
    async function fetchPredictionData() {
      try {
        const response = await fetch('/predictions.csv');
        if (!response.ok) {
          console.warn('Could not fetch predictions.csv, falling back to API');
          // Fallback to API endpoint if CSV not available
          const apiResponse = await fetch('/api/predictions');
          if (apiResponse.ok) {
            const data = await apiResponse.json();
            setGeojsonData(data);
          }
          return;
        }
        const csvText = await response.text();
        // Parse CSV to GeoJSON or suitable format here (simplified)
        // For now, just log or set raw CSV text
        console.log('CSV data fetched:', csvText);
        // TODO: parse CSV to geojsonData
      } catch (error) {
        console.error('Error fetching prediction data:', error);
      }
    }
    fetchPredictionData();
  }, []);

  // Reports state and fetch
  useEffect(() => {
    async function fetchReports() {
      try {
        const response = await fetch('/api/reports');
        if (response.ok) {
          const data = await response.json();
          setReports(data);
        }
      } catch (error) {
        console.error('Error fetching reports:', error);
      }
    }
    fetchReports();
  }, []);

  const handleReportSubmit = async (report) => {
    try {
      const response = await fetch('/api/reports', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(report),
      });
      if (response.ok) {
        setReports((prev) => [...prev, report]);
      } else {
        alert('Failed to submit report');
      }
    } catch (error) {
      console.error('Error submitting report:', error);
      alert('Error submitting report');
    }
  };

  const handleToggleReport = () => {
    setShowReport(!showReport);
  };

  return (
    <ThemeProvider theme={theme}>
      <Box sx={{ display: 'flex', height: '100vh' }}>
        <CssBaseline />
        <AppBar position="fixed" sx={{ zIndex: (theme) => theme.zIndex.drawer + 1 }}>
          <Toolbar sx={{ justifyContent: 'space-between' }}>
            <Typography variant="h6" noWrap component="div">
              Rockfall Predictor - Dashboard
            </Typography>
          </Toolbar>
        </AppBar>
        <Sidebar
          riskFilters={riskFilters}
          onRiskFiltersChange={setRiskFilters}
          riskRange={riskRange}
          onRiskRangeChange={setRiskRange}
          onToggleReport={handleToggleReport}
          showReport={showReport}
        />
        <Box component="main" sx={{ flexGrow: 1, bgcolor: 'background.default', p: 3, marginTop: '64px', overflowY: 'auto' }}>
          <MapView
            riskFilters={riskFilters}
            riskRange={riskRange}
            mineLocation={mineLocation}
            onGeojsonChange={handleGeojsonChange}
            geojsonData={geojsonData}
          />
          <Legend />
          {showReport && (
            <Report
              geojson={geojsonData}
              onMineLocationChange={handleMineLocationChange}
              reports={reports}
              onReportSubmit={handleReportSubmit}
            />
          )}
        </Box>
      </Box>
    </ThemeProvider>
  );
}
