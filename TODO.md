# TODO - Enhance Frontend UI and Add Features Reflecting predict.py Results

## 1. Frontend UI Styling Improvements
- Improve overall layout and spacing in App.jsx and Sidebar.jsx
- Enhance color scheme and typography for better visual appeal
- Update Legend.jsx styling for clarity and modern look
- Add responsive design considerations

## 2. Dynamic Data Integration
- Modify App.jsx to fetch prediction data from backend API or load predictions.csv
- Pass live prediction data as props to MapView, Report, and Legend components

## 3. MapView Enhancements
- Display live prediction geojson data on the map instead of static sample
- Add visual alerts (e.g., buzzer sound, flashing markers) for high risk areas
- Improve map popups with detailed prediction info (risk probability, danger level, etc.)

## 4. Report Component Enhancements
- Show detailed risk statistics and summaries based on live prediction data
- Allow report submission to backend API and update report list dynamically

## 5. Sidebar Improvements
- Add controls to trigger prediction runs or refresh data (optional)
- Improve filter UI and interaction feedback

## 6. API Integration
- Integrate frontend with backend FastAPI endpoints:
  - GET /predict or load predictions.csv for prediction data
  - POST /reports and GET /reports for report management

## 7. Testing and Validation
- Test frontend UI changes for usability and responsiveness
- Verify data integration correctness and error handling
- Ensure smooth user experience with alerts and notifications

---

I will proceed with these steps incrementally and update the TODO.md as I complete each step.
