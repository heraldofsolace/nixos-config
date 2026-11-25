{
  blazar.utils.vivoOfficeKit.homeManager =
    { self', ... }:
    {
      home.packages = [ self'.packages.vivo-office-kit ];
    };
}
