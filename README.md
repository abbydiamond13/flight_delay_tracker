# GRADER NOTES
The ONLY flight that works for this app (mock data) without subscribing to the API is UA4474, from EWR to PIT. If you test other flights, it WILL NOT work, and just show the UA 4474 data. 

# Pitch

For my final project, I decided to make an app that tracks how often a particular flight is delayed. This idea stemmed from the fact I fly the same route from Newark to Pittsburgh and back very often, and I feel like it has been delayed a disproportionate amount. This is true, since that flight is sent 4-5 times a day, while larger flights with more people to further destinations may only have one or two flights a day. So, when faced with which flights to delay, airlines and air traffic control may pick a smaller/more frequent route to delay instead.
Furthermore, flights in the morning are less likely to delay than flights in the evening. This is especially the case for planes that fly multiple routes in one day, because a small delay in the morning can snowball into a large delay in the evening. This app is made for frequent travelers who want to get the most out of their traveling experience, and for non frequent travelers to make sure their important flights will not be delayed. It can also be used for people hunting for airline credits. After a pile of delays and cancellations, sometimes airlines offer lots of credit to travelers as a thank you, or to move to a later flight. This is great for travelers without important destinations and can afford an extra day. 

# Screenshots

| Search | Flight details |
|---|---|
| <img src="docs/screenshots/search.png" width="300" alt="Search screen showing a Result"> | <img src="docs/screenshots/detail.png" width="300" alt="Detail screen with on-time rings and delay bar charts"> |

# API Used

**[AeroDataBox](https://aerodatabox.com)**, accessed through RapidAPI (on the free Basic plan).
I used the delay endpoint of this API to get the delay statistics. It gives us these stats, alongside airport and schedule. The entries include all the data we needed, included median delay, percentiles, flights counted, and how many flights were in each delay range. Without a key, the app loads a saved response for UA 4474 specifically for assets/mock/mock_delays.json so the app can be tested without paying.


# MVVM Explanation:

## Models: Describe what the app's data looks like. 
- **flight_delay_stats.dart**
    This file turns the AeroDataBox JSON response into dart objects the app can work with later. The one roadblock in this part that I am glad I caught was that one flight number may have multiple origins and destinations, so this class made sure that it can parse it and choose the correct one in the ViewModel. Additionally, the JSON is nested unlike the examples we did in class, so there needed to be more layers. 
    - FlightDelayStats: the full response for one particular flight number.
    - DelayStats, DelayBracket, and DelayPercentile: The stats that the app will work with later, including median delay, number of flights, delay ranges, and percentiles.
- **flight_query.dart**
    This file is so users can search using multiple facts (flight number, departure airport, and arrival airport). It also allows users to save flights for later (the hash code). It puts all the necessary data into one object. 

## Services: Hand data to the VMs as models. 
- **flight_delay_source.dart**
    The interface both services follow, so the VM works with either one without knowing which it has. Also holds the shared error types and the JSON parsing function.
    Based on MP2's MessageService interface. JSON parsing happens on an isolate to prevent UI freezes.
- **aerodatabox_service.dart**
    Used when we actually want to use the real API. Based on LaunchLibraryAPI from class. There are also failures that can happen that times the request out.
- **mock_flight_delay_service.dart**
    Loads the sample data taken as a JSON from the AeroDataBox website from one call. This is to prevent using my API limit and this project costing money. Based on MP2s JsonMessageService. 
- **config.dart** 
    Makes sure the API key is read as the app starts up, so it's not hardcoded into the code and therefore on github. 

## ViewModels:
- **flight_delay_rows.dart**
    The display-ready classes the detail screen shows. Similar to MP3s PositionRow. All fields are final and pre-formatted.
- **flight_delay_builder.dart**
    Builds classes from the raw models. Picks the right route, does math for on time percentages, builds the chart, and writes a summary. Simular to the PortfolioVM.rows getter.
- **flight_search_vm.dart**
    Runs the flight searches and also does state management. Similar to LaunchListVM. Makes sure the users input is correct as well.
- **flight_search_vm.dart**
    Controls the list of flights. The drag and drop gesture saves a flight, and swipe deletes it. Also makes sure the same flight can't be saved twice. 

## UI/Views
**search_screen.dart**
    The flight search form, including the flight number plus 3 letter airport codes. Shows any results below it. Shows different states, including the spinner, and error message, no data, or the summary. 
- **detail_screen.dart**
    The details that pop up when you press a card. 
- **home_screen_dart**
    Shows the bottom bar and can switch between screens.
- **my_flights_screen.dart**
    The saved flights list. Tapping it runs the search again and opens the detail screen. Also will show instructions on how to save a flight if there is nothing there.

# MVVM Diagram


**How data flows:** a View calls a command on a ViewModel (like `search()`). The ViewModel asks a Service for data, the Service returns Models, and the ViewModel turns those Models into display-ready rows. When the ViewModel calls `notifyListeners()`, the Views rebuild with the new state. Views never call Services or do math themselves.



# Main
**app.dart, main.dart**
    Registers the services and VMs with MultiProvider. Based on what we have done for all the MPs when coding this part of the app. Also added a mock home_screen file so we can test the app before coding the actual UI.


# Advanced Features

## Advanced Feature 1: Gestures 
- **save_flight_drag.dart**
    On the detail screen, drag the flight card onto the drop zone at the bottom to save it to my Flights. The zone grows and highlights while a card is held over it. Basd on Pinkesh Darji's
    [flutter_drag_and_drop](https://github.com/pinkeshdarji/flutter_drag_and_drop) from the course materials. Also, a user can swipe a saved flight to the left and remove it, along with an undo button.

## Advanced Feature 2: Animation
The animations added include detail_screen, search_screen, and save_flight_drag. The ring showing on time flights fill up, the delay bars grow, and the drop zone grows on hover. They are all implicit, and are all 200-500ms to not cause excess friction. 

# Testing:
- **flight_search_vm_test.dart**
    VM Unit test for FlightSearchVM. Fake data stands in for the API. Makes sure the math is done correctly, and states are managed correctly
- **my_flights_screen_test.dart** - widget test for swipe to remove: swiping a saved flight removes it and shows Undo, and tapping
  Undo brings it back.
- **search_screen_test.dart** - widget tests for the search screen's error state (message + Try again button) and empty state.
Both based on the widget tests discussed in class, and on the class github.
    
# Build Instructions

### Setup
```
git clone https://github.com/YOUR-USERNAME/flight_delay_tracker.git
cd flight_delay_tracker
flutter pub get
```

### Run with mock data
```
open -a Simulator
flutter run
```
Uses the UA 4474 data as mentioned earlier. Anything that is put into the search bar will return this data. 

### Run with live data
Sign up at [RapidAPI](https://rapidapi.com), search for AeroDataBox, and subscribe to the free Basic plan.
Put your API key on the command line:
```
flutter run --dart-define=AERODATABOX_KEY=your_key_here
```

# Possible edge cases:
**Flight number that doesn't exist (especially when we are using mock data)**
The mock data test doesn't let us see if a particular flight number doesn't exist. The test tells us that the feature works, though, so it's okay!


# Future work
**Doing to/from search based on routes only**
Right now, the API given has us ONLY able to search with flight numbers, and routes as a secondary. This would be great to edit the data so we can search by route instead of number.
**Have flights save after closing the app**
Right now, the flights only stay if you are in the same session. Having an account feature that saves flights would be worth looking into in the future. 
**Compare flights side by side**
So users can choose the route that they most want to. 


