# Fill @name@ fields with the store paths and settings supplied by the module.
file: values:
let
  names = builtins.attrNames values;
in
builtins.replaceStrings (map (name: "@${name}@") names) (map (
  name: toString values.${name}
) names) (builtins.readFile file)
