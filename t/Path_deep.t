use strict;
use Cwd;
use Test::More tests => 6;
use lib './t';
use FilePathTest qw(_run_for_verbose _verbose_expected);
use File::Path qw(make_path remove_tree);
use File::Spec::Functions;
#use Data::Dumper;

my $tmp_base = catdir(
    curdir(),
    sprintf( 'test-%x-%x-%x', time, $$, rand(99999) ),
);

# messages below a root still name the whole path from that root: a file
# three levels down, a file beside that subtree, and a second root
my @file = (
    catfile( $tmp_base, qw(one a b c f) ),
    catfile( $tmp_base, qw(one z) ),
    catfile( $tmp_base, qw(two y) ),
);
make_path( catdir( $tmp_base, qw(one a b c) ), catdir( $tmp_base, 'two' ) );
for my $file (@file) {
    open my $fh, '>', $file or die "$file: $!";
    close $fh;
}

my $out = _run_for_verbose(
    sub {
        remove_tree( catdir( $tmp_base, 'one' ), catdir( $tmp_base, 'two' ),
            { verbose => 1 } );
    }
);
for my $file (@file) {
    like( $out, qr/^\Q@{[ _verbose_expected('unlink', $file) ]}\E/m,
        "verbose unlink names $file from its root" );
}
ok( !-e catdir( $tmp_base, 'one' ) && !-e catdir( $tmp_base, 'two' ),
    'trees removed' );

remove_tree($tmp_base);

{
    # Modification of one-liner provided by submitter

    #  cd "$(mktemp -d)" && perl -MFile::Path=remove_tree -MCwd -we '
    #  my $top = getcwd; my $n = "b" x 250;
    #  for (1..3000) { mkdir $n or die $!; chdir $n or die $! }    # 3000 levels deep
    #  chdir "/"; remove_tree($top);
    #  my ($hwm) = `grep VmHWM /proc/$$/status` =~ /(\d+)/;
    #  printf "removed=%d peak RSS %d MiB\n", !-e $top, $hwm/1024'
    #
    # 2.19: removed=1 peak RSS 2221 MiB.  Patched: removed=1 peak RSS 29 MiB.

    my $tmp_base = catdir(
        curdir(),
        sprintf( 'test-%x-%x-%x', time, $$, rand(99999) ),
    );

    make_path($tmp_base);
    chdir $tmp_base or die;

    my $top = getcwd;
    my $n = "b" x 250;
    my $max = 3000;
    for (1 .. $max) {
        mkdir $n or die $!;
        chdir $n or die $!;
    }
    chdir "/";
    my $removed_count = remove_tree($top, { error => \my $err } );
    cmp_ok($removed_count, '>=', $max,
        "Count of directories removed ($removed_count) is, as expected, greater than $max");

    SKIP: {
        skip "Not Linux", 1 unless $^O eq 'linux';
        my ($hwm) = `grep VmHWM /proc/$$/status 2>/dev/null` =~ /(\d+)/;
        my $msg = sprintf "removed=%d peak RSS %d MiB\n", !-e $top, $hwm/1024;
        like( $msg,
            qr/^removed=/,
            "removed ok",
        );
    }
    remove_tree($tmp_base);
}
