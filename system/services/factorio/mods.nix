{ lib, ... }:
let
  flib = {
    name = "flib";
    version = "0.17.2";
    hash = "sha256-CkjBXcD8bBO7P+gpO6bLNaB/Ow8303rLUKsw4y6OAZ0=";
  };
  fluid-wagon-color-mask = {
    name = "FluidWagonColorMask";
    version = "2.1.0";
    hash = "sha256-U5lvjAwWm20S1kWTAwqkvYz+o1x9pZvJgijC2KSUunM=";
  };
in
[
  {
    name = "AutoDeconstruct";
    version = "1.1.4";
    hash = "sha256-GmQM7DiQ7aEthqNXVTkEf0pz2RxcMqir260wcTYbyC4=";
  }
  {
    name = "Automatic_Train_Painter";
    version = "2.1.0";
    hash = "sha256-QH3hdSMLmoEbUmXNZKKtIlpG0/R8k8jsBi2J0CzHno8=";
    recommendedDeps = [ fluid-wagon-color-mask ];
  }
  {
    name = "Better_Starmap_Background";
    version = "2.4.2";
    hash = "sha256-tHLi0Kn6MB+KRF+M3nofXx/DJcgloeDgbEBJBeIfIzM=";
  }
  {
    name = "bring-back-space-casino";
    version = "1.0.2";
    hash = "sha256-TMg06wSwhflw4jZFW5bvIwOUc+VJ3Lrq6YjIGnng0vU=";
  }
  {
    name = "bullet-trails";
    version = "0.8.0";
    hash = "sha256-irBsScfbOfg1JhTxJGVdLdJv8crQRoU/nbq/VcO9fMg=";
  }
  {
    name = "dqol-resource-monitor";
    version = "1.7.3";
    hash = "sha256-vifOm/VOlfvTH0oDCEiVhY7hf3Tck4Y/hB0O4lg6ZV4=";
  }
  {
    name = "even-distribution-updated";
    version = "1.0.3";
    hash = "sha256-OLz8g5j55tu5qlhs4ua9eqa/Mhdrv8yC+n/3qFzHrzo=";
  }
  {
    name = "ghost-combinator";
    version = "1.1.0";
    hash = "sha256-E5SIlh9dKjR5VUjfW2E2Oy48ULImhM9IUy1CswZsxu4=";
    deps = [ flib ];
  }
  {
    name = "helmod";
    version = "2.4.2";
    hash = "sha256-fhpQUCBGj9T/6AZ9ib26mA03wgahH1TzSxgz3s2gjUc=";
  }
  {
    name = "Honk";
    version = "5.2.1";
    hash = "sha256-GQX/QlmWat6JUg9dy/dHPyexqc/Yj/pWMCRNXhbfid4=";
  }
  {
    name = "pushbutton";
    version = "2.1.0";
    hash = "sha256-LyONBH76X44/SPb260UzkeTkyF4ra230IvSKVY8df/8=";
  }
  {
    name = "RealisticReactorGlow";
    version = "1.210.0";
    hash = "sha256-KVdy1P7FmbVNchmuWVhjP+9KOvcfZxa5amhdze7xM5U=";
  }
  {
    name = "rec-blue-plus";
    version = "1.5.2";
    hash = "sha256-wAE9P8pm2k5f6Y0ScrefEMFDayFLUrIgMRkO13Z51GI=";
  }
  {
    name = "squeak-through-2";
    version = "0.2.1";
    hash = "sha256-JedqvdO5SDIVArecGfahZ/ZK4HBo3xIfV7aHXu4WKl8=";
  }
  {
    name = "textplates";
    version = "0.8.0";
    hash = "sha256-dzOCEMuTMLOLKElCy3FowZrNg53RTEN9IMgho/UZzFI=";
  }
  {
    name = "Todo-List";
    version = "19.15.3";
    hash = "sha256-QbAMPQmGIWyhjths0TIy1LTaUa8qMlcVnpCzjzB6dl4=";
  }
  {
    name = "UPSFriendlyNixieTubeDisplay";
    version = "0.4.3";
    hash = "sha256-qFqCmaFZshyTKzPfHJF9jXDFnPemm58u/cgmW9+yBUg=";
    deps = [ flib ];
  }
  {
    name = "uranium_geiger_continued";
    version = "0.6.0";
    hash = "sha256-YT1NzE0PR7vxf1bEmVW7l/osq8pC3U8xWMwwB52r6bs=";
  }
]
