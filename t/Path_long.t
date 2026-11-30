use strict;
use Test::More;
use File::Path qw(make_path remove_tree);
use File::Spec::Functions;

my $tmp_base = catdir(
    curdir(),
    sprintf( 'test-%x-%x-%x', time, $$, rand(99999) ),
);

# far longer than PATH_MAX, in many short components
my $long = join '/', $tmp_base, ('a') x 3000;
$! = 0;
-d $long;
plan skip_all => 'over-long paths do not fail with ENAMETOOLONG here'
    unless $!{ENAMETOOLONG};
plan tests => 2;

make_path($tmp_base);
make_path( $long, { error => \my $err } );
is( scalar @{$err}, 1, 'one error for an over-long path' );
ok( !-e catdir( $tmp_base, 'a' ), 'nothing created for an over-long path' );

remove_tree($tmp_base);
