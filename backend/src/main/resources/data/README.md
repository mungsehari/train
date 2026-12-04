# Station data

`stations.json` is from DataMeet's Indian Railways data (https://github.com/datameet/railways).
It was collected around 2016. The repository does not state a license, so check with the
authors before any commercial use.

It is loaded into the database at startup by `StationDataLoader`. No station is hardcoded in Java.
To update stations, replace this file or point the loader at a newer source.

# Transit data (local trains and metro)

`transit.json` lists city lines, with the stations of each line in order, first and last train,
and the gap between trains at peak and off-peak hours.
It was written by hand and is **approximate**. Replace it with official operator data before relying on it.
Add a city or line by adding an entry to the file, no code change is needed.
